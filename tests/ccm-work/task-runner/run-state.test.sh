#!/usr/bin/env bash
# run-state.test.sh — scripts/run-state.sh status in throwaway repos: each word, the lines, the exits. Then, in the marketplace
#   repo, the same fixture given to every reader, with run-state.sh found (the source sibling, or the plugin registry) and not.
# Misses: ccm-guard's compact.ts (tests/compact.test.ts, ccm-guard's own); drift-review, which a model reads.
set -u
unset CLAUDE_PROJECT_DIR CLAUDE_CONFIG_DIR CLAUDE_PLUGIN_DATA CLAUDE_PLUGIN_ROOT CC_REMIND CC_REVIEW_NUDGE CC_CARDLINT GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE
here=$(cd "$(dirname "$0")" && pwd) || exit 1
RS="$here/../run-state.sh"
PLUGINS=$(cd "$here/../../../../plugins" && pwd)
command -v git >/dev/null 2>&1 && command -v jq >/dev/null 2>&1 || { echo "SKIP: git and jq are required"; exit 0; }
pass=0; fail=0
check() { if [ "$2" = "$3" ]; then echo "PASS: $1"; pass=$((pass + 1)); else echo "FAIL: $1 — want [$2], got [$3]"; fail=$((fail + 1)); fi; }
WS=$(mktemp -d) || exit 1; trap 'rm -rf "$WS"' EXIT
WS=$(cd "$WS" && pwd -P); mkdir -p "$WS/home" "$WS/tmp"; export HOME="$WS/home" GIT_CONFIG_NOSYSTEM=1 TMPDIR="$WS/tmp"

# The path has a space in it: a reader that drops a quote fails here.
R="$WS/my proj"; TR="$R/.cc-artifacts/task-runner"; SET="$R/.cc-artifacts/taskmaster/tasks/demo"; IDX="$SET/00-INDEX.md"
mkdir -p "$R/app"; git -C "$R" init -q && git -C "$R" symbolic-ref HEAD refs/heads/master
g() { git -C "$R" -c user.name=t -c user.email=t@t -c commit.gpgsign=false "$@"; }
[ "$(git -C "$R" rev-parse --git-dir)" = .git ] || { echo "FAIL: $R is not a repo of its own"; exit 1; }
printf '.cc-artifacts/\n.claude/\n' > "$R/.gitignore"; g add -A && g commit -qm init; SHA=$(g rev-parse HEAD)

old() { touch -h -t 202601010000 "$@" 2>/dev/null || touch -t 202601010000 "$@"; }
index() { local n s; mkdir -p "$SET"; rm -f "$IDX"; { printf '# Index\n\n| Card | Status |\n|---|---|\n'; n=0; for s in "$@"; do n=$((n + 1)); printf '| 0%s | %s |\n' "$n" "$s"; done; } > "$IDX"; }
reg() { # [<branch>] [<session>]
  mkdir -p "$TR"
  jq -nc --arg b "${1-master}" --arg o "${2-S1}" --arg s "$SHA" '{slug:"demo",base:$s,branch:$b,start_sha:$s,index_path:".cc-artifacts/taskmaster/tasks/demo/00-INDEX.md",session_id:$o}' > "$TR/active-run.json"
}
scope() { local s; for s in "$@"; do printf '{"allow":["src/"],"task":"01"}' > "$TR/$s"; done; }
# fx <state>: a run in that state, one card delegated, so its only scope file is scope-01.json.
fx() {
  rm -rf "$R/.cc-artifacts" "$R/.claude"; index pending done; reg; scope scope-01.json
  case "$1" in
    other-session) reg master S9; scope scope-01.json ;;
    other-branch) reg elsewhere S1; scope scope-01.json ;;
    abandoned) reg elsewhere S9 ;;
    closed-cards) index done 'parked (split: 03)' skipped ;;
    idle) old "$IDX" "$TR"/*.json ;;
    none) rm -f "$TR/active-run.json" ;;
    closed) mv "$TR/active-run.json" "$TR/closed-run.json" ;;
  esac
}
STATES="live idle other-session other-branch closed-cards none"
status() { (cd "$R" && bash "$RS" status --session S1 "$@" 2>/dev/null); }
word() { status "$@" | sed -n 's/^run=//p'; }

# --- the lines and the exits
out=$(status); check "no task-runner directory: no output, exit 0" "|0" "$out|$?"
for s in $STATES; do fx "$s"; check "run=$s" "$s" "$(word)"; done
fx live; check "every line of a live run, in order" "run=live
slug=demo
branch=master
owner=S1
start_sha=$SHA
index=.cc-artifacts/taskmaster/tasks/demo/00-INDEX.md
scope=$TR/scope-01.json" "$(status)"
fx idle; check "a run that is not live prints no scope line" 0 "$(status | grep -c '^scope=')"
fx none; check "no active-run.json: run=none alone" "run=none" "$(status)"
fx live; scope scope.json scope-02.json; old "$TR/scope-01.json"
check "scope.json and scope-<id>.json count; one older than active-run.json does not" "scope=$TR/scope.json scope=$TR/scope-02.json" "$(status | grep '^scope=' | tr '\n' ' ' | sed 's/ $//')"

# --- closed-run.json: read with --closed and no active run only, so a caller that does not ask reads the run=none it read before
fx closed; check "a closed run, not asked for: run=none alone, as with no run file" "run=none" "$(status)"
check "--closed: its lines under run=closed, no scope line" "run=closed
slug=demo
branch=master
owner=S1
start_sha=$SHA
index=.cc-artifacts/taskmaster/tasks/demo/00-INDEX.md" "$(status --closed)"
fx closed; jq -c '.branch = "elsewhere"' "$TR/closed-run.json" > "$WS/j" && cat "$WS/j" > "$TR/closed-run.json"
check "--closed: another branch's closed run names that branch, for the caller to compare" "run=closed branch=elsewhere" "$(status --closed | grep -E '^(run|branch)=' | tr '\n' ' ' | sed 's/ $//')"
for s in live idle other-session other-branch closed-cards; do fx "$s"; printf '{"slug":"old","branch":"old","start_sha":"old"}' > "$TR/closed-run.json"
  check "--closed beside a registered run ($s): that run is told, not the closed one" "$(status)" "$(status --closed)"; done
fx none; check "--closed with neither file: run=none alone" "run=none" "$(status --closed)"
rm -rf "$R/.cc-artifacts"; check "--closed with no task-runner directory: no output" "" "$(status --closed)"
fx closed; mkdir -p "$R/.claude"; mv "$TR" "$R/.claude/task-runner"; check "--closed reads .claude/task-runner/ too" closed "$(word --closed)"
fx closed; printf '{oops' > "$TR/closed-run.json"; err=$( (cd "$R" && bash "$RS" status --closed) 2>&1 >/dev/null)
check "a malformed closed-run.json: empty values, nothing on stderr" "|run=closed slug= branch= owner= start_sha= index=" "$err|$(status --closed | tr '\n' ' ' | sed 's/ $//')"

# --- session, branch, TTL, index
fx other-session; check "without --session no run is another's" live "$( (cd "$R" && bash "$RS" status) | sed -n 's/^run=//p')"
fx live; reg master ""; check "a run naming no session is anyone's" live "$(word)"
fx other-branch; g checkout -q --detach; check "a detached HEAD matches any branch" live "$(word)"; g checkout -q master
fx idle; touch "$IDX"; check "a card moved today keeps an old run live" live "$(word)"
fx idle; mv "$IDX" "$SET/real.md"; ln -s real.md "$IDX"; old "$IDX"; touch "$SET/real.md"; check "a symlinked 00-INDEX.md counts by its target's time" live "$(word)"
old "$SET/real.md"; check "twin: and with an old target is idle" idle "$(word)"
fx closed-cards; mv "$IDX" "$SET/real.md"; ln -s real.md "$IDX"; check "a symlinked 00-INDEX.md's closed cards are read" closed-cards "$(word)"
fx live; reg elsewhere S9; check "two tests failing: the first in cc_run_live's order is named" other-session "$(word)"
fx live; rm "$IDX"; check "an index that is gone leaves the run live" live "$(word)"

# --- legacy directory, malformed files, arguments
fx live; mkdir -p "$R/.claude"; mv "$TR" "$R/.claude/task-runner"
check "a run under .claude/task-runner/ is read" "live $R/.claude/task-runner/scope-01.json" "$(word) $(status | sed -n 's/^scope=//p')"
mkdir -p "$TR"; check "until .cc-artifacts/task-runner/ exists" none "$(word)"
for j in '{oops' '[1]' 'null' ''; do fx live; printf '%s' "$j" > "$TR/active-run.json"; scope scope-01.json
  err=$( (cd "$R" && bash "$RS" status --session S1) 2>&1 >/dev/null); out=$(status); rc=$?
  check "active-run.json holding [$j]: live, empty values, nothing on stderr" "0||run=live slug= branch= owner= start_sha= index= scope=$TR/scope-01.json" "$rc|$err|$(printf '%s' "$out" | tr '\n' ' ')"; done
fx live; jq -c '.slug = "a\nrun=none"' "$TR/active-run.json" > "$WS/j" && cat "$WS/j" > "$TR/active-run.json"; scope scope-01.json
check "a newline in a value stays on its line" "slug=a run=none" "$(status | grep '^slug=')"
fx live; check "from a subdirectory" live "$(cd "$R/app" && bash "$RS" status --session S1 | sed -n 's/^run=//p')"
check "--cwd names the project" live "$(cd / && bash "$RS" status --cwd "$R/app" --session S1 | sed -n 's/^run=//p')"
out=$(bash "$RS" status --cwd "$WS/nowhere" 2>/dev/null); check "a directory that is not there: exit 1, no output" "1|" "$?|$out"
for a in "" "owed" "status --nope" "status --cwd"; do bash "$RS" $a >/dev/null 2>&1; check "usage error [$a]: exit 2" 2 "$?"; done
fx live; before=$(find "$R" | sort | cksum); status >/dev/null; check "status writes nothing" "$before" "$(find "$R" | sort | cksum)"

# --- scope.sh, the hook that enforces the lock, agrees on every state
for s in $STATES; do fx "$s"
  w=$(jq -nc --arg c "$R" '{hook_event_name:"PostToolUse",tool_name:"Edit",session_id:"S1",cwd:$c,tool_input:{file_path:"lib/x.ts"}}' | bash "$here/../../hooks/scope.sh" 2>/dev/null)
  check "scope.sh warns exactly when run=live ($s)" "$([ "$(word)" = live ] && echo warns || echo silent)" "$([ -n "$w" ] && echo warns || echo silent)"; done

if [ ! -f "$PLUGINS/skill-router/hooks/compact-capsule.sh" ] || [ ! -f "$PLUGINS/brain/hooks/inject.sh" ]; then
  echo "SKIP: not in the marketplace repo — the reader cases"; echo "---- run-state.sh: $pass passed, $fail failed ----"; [ "$fail" -eq 0 ]; exit
fi

# --- every reader, from the source tree (BY=source, run-state.sh is its sibling) or copied out alone (BY=alone, no registry)
for p in skill-router brain taskmaster code-review; do mkdir -p "$WS/alone/$p"; cp -R "$PLUGINS/$p/hooks" "$PLUGINS/$p/scripts" "$WS/alone/$p/" 2>/dev/null; done
BY=source
hook() { # <plugin>/<hook>, payload on stdin -> its additionalContext or plain output
  local h="$PLUGINS/$1"; [ "$BY" = source ] || h="$WS/alone/$1"
  bash "$h" 2>"$WS/err" | { o=$(cat); printf '%s' "$o" | jq -r '.hookSpecificOutput.additionalContext // empty' 2>/dev/null || printf '%s\n' "$o"; }
}
capsule() { jq -nc --arg c "$R" '{hook_event_name:"SessionStart",source:"compact",cwd:$c,session_id:"S1"}' | hook skill-router/hooks/compact-capsule.sh; }
lock() { capsule | sed -n 's/^- scope lock active — \(.*\) (edits.*/\1/p'; }
named() { capsule | sed -n 's/^- registered task-runner run .demo. on branch \([^ ]*\), cards.*/\1/p; s/^- registered task-runner run .demo. on branch [^ ,]*, \(.*\), cards at.*/\1/p'; }
D=.cc-artifacts/task-runner
for s in live:master: idle:'idle over 24 h' other-session:'registered by another session' other-branch:'not the branch checked out' closed-cards:'every card closed'; do
  w=${s%%:*}; x=${s#*:}; x=${x%:}; fx "$w"; BY=source
  check "compact-capsule, $w: the run line says so" "$x" "$(named)"
  check "compact-capsule, $w: the lock is named only when live" "$([ "$w" = live ] && echo "$D/scope-01.json")" "$(lock)"
  BY=alone; check "compact-capsule without task-runner, $w: the run, and scope-01.json as a lock (F50)" "$(jq -r .branch "$TR/active-run.json") $D/scope-01.json" "$(named) $(lock)"
done
BY=source; fx live; scope scope-02.json scope-03.json scope-04.json scope-05.json scope-06.json
check "six locks: four named, the rest counted" "$D/scope-01.json, $D/scope-02.json, $D/scope-03.json, $D/scope-04.json, +2 more" "$(lock)"
BY=alone; check "the same without task-runner" "$D/scope-01.json, $D/scope-02.json, $D/scope-03.json, $D/scope-04.json, +2 more" "$(lock)"
fx live; rm "$TR/scope-01.json"
for BY in source alone; do check "no scope file: no lock ($BY)" "" "$(lock)"; done

map() { mkdir -p "$R/.cc-artifacts/brain"; printf 'built: %s · 1 areas\n# Index\n' "$(g rev-parse HEAD~1)" > "$R/.cc-artifacts/brain/INDEX.md"; }
printf 'x\n' > "$R/one.txt"; g add -A && g commit -qm one
brain() { map; jq -nc --arg c "$R" '{hook_event_name:"SessionStart",source:"startup",cwd:$c,session_id:"S1"}' | hook brain/hooks/inject.sh | sed -n 's/.*changed) — \([A-Za-z]*\).*/\1/p'; }
for BY in source alone; do
  fx live; check "brain during a delegated run offers (F50, $BY)" offer "$(brain)"
  rm "$TR/scope-01.json"; check "twin: with no scope file it offers too, never orders ($BY)" offer "$(brain)"
  rm -rf "$TR"; check "twin: with no run it offers too, never orders ($BY)" offer "$(brain)"
  for s in idle other-session other-branch closed-cards none; do fx "$s"; check "brain, $s: a scope file on disk still offers ($BY)" offer "$(brain)"; done
done
fx live; old "$TR/scope-01.json"
BY=source; check "compact-capsule: a live run's leftover scope file is no lock" "" "$(lock)"; check "brain beside that leftover offers" offer "$(brain)"
BY=alone; check "brain without ccm-work: offers beside it too" offer "$(brain)"

card() { printf '# 01 — a\n\n- **Verify:** `pytest -k x`\n' > "$SET/01-a.md"; }
lint() { card; jq -nc --arg c "$R" --arg t "$WS/$BY-$w.jsonl" '{hook_event_name:"PostToolUse",tool_name:"Edit",session_id:"S1",transcript_path:$t,cwd:$c,tool_input:{file_path:"src/x.ts"}}' | hook taskmaster/hooks/card-lint-observe.sh | grep -c 'card-lint:'; }
debt() { # a context whose base is HEAD, then 8 new files, then the run in state $1: 1 when the hook speaks
  local i; rm -rf "$R/.cc-artifacts"; say >/dev/null; for i in 1 2 3 4 5 6 7 8; do echo x > "$R/$BY-$w-$i.ts"; done; g add -A; g commit -qm more >/dev/null; fx "$1"; say | grep -c 'no review'
}
say() { jq -nc --arg c "$R" --arg t "$WS/d-$BY-$w.jsonl" '{hook_event_name:"UserPromptSubmit",session_id:"S1",transcript_path:$t,cwd:$c,prompt:"proceed"}' | CLAUDE_PLUGIN_DATA="$WS/data" hook code-review/hooks/review-debt.sh; }
for s in live:1:0 idle:0:1 other-session:0:0 other-branch:0:1 closed-cards:0:0; do
  IFS=: read -r w l d <<EOF
$s
EOF
  BY=source; fx "$w"; check "card-lint-observe, $w: warns only on a live run" "$l" "$(lint)"
  check "review-debt, $w: silent unless the run is idle or another branch's" "$d" "$(debt "$w")"
  BY=alone; fx "$w"; check "card-lint-observe without task-runner, $w: warns, as before" 1 "$(lint)"
  check "review-debt without task-runner, $w: silent, as before" 0 "$(debt "$w")"
done

# A closed run is no run to every reader: each says of it what it says with no run file at all.
for BY in source alone; do
  # One commit, so ccm-work's map is one file behind: it offers the refresh, run or no run.
  printf 'x\n' > "$R/$BY-one.txt"; g add -A; g commit -qm one >/dev/null
  for s in none closed; do fx "$s"; rm "$TR/scope-01.json"; check "brain, $s, no scope file: it offers the refresh ($BY)" offer "$(brain)"; done
  w=none; fx none; n="$(capsule)"; l="$(lint)"; d="$(debt none)"
  w=closed; fx closed; check "compact-capsule reads a closed run as none ($BY)" "$n" "$(capsule)"
  check "card-lint-observe reads a closed run as none ($BY)" "$l" "$(lint)"
  check "review-debt reads a closed run as none ($BY)" "$d" "$(debt closed)"
done
fx closed; check "compact-capsule --run-state, what compact.ts reads: run=none" "run=none" "$(bash "$PLUGINS/skill-router/hooks/compact-capsule.sh" --run-state "$R" "$R" S1)"

BY=source; w=abandoned; check "review-debt: another session's run for another branch does not silence" 1 "$(debt abandoned)"

# --- which run-state.sh an installed plugin finds: the capsule, copied alone, under a registry naming stub copies
CACHE="$HOME/.claude/plugins/cache/mk/ccm-work"; REGF="$HOME/.claude/plugins/installed_plugins.json"; mkdir -p "${REGF%/*}"
stub() { mkdir -p "$CACHE/$1/parts/task-runner/scripts"; printf '#!/bin/sh\necho run=live\necho slug=demo\necho branch=%s\n%s\n' "$1" "${2:-exit 0}" > "$CACHE/$1/parts/task-runner/scripts/run-state.sh"; }
row() { printf '{"scope":"%s","projectPath":"%s","installPath":"%s/%s"}' "$1" "$2" "$CACHE" "$3"; }
rows() { local IFS=,; printf '{"version":2,"plugins":{"ccm-work@mk":[%s]}}' "$*" > "$REGF"; }
found() { capsule | sed -n 's/^- registered task-runner run .demo. on branch \([^ ,]*\).*/\1/p'; }
BY=alone; fx live; stub 1.9.0; stub 1.10.0; stub 2.0.0 'exit 1'; mkdir -p "$CACHE/0.1.0/parts/task-runner/scripts"
rows "$(row local "$R" 1.9.0)"; check "installed for this project: its run-state.sh answers" 1.9.0 "$(found)"
rows "$(row user "" 1.9.0)"; check "a user-scope install answers" 1.9.0 "$(found)"
rows "$(row user "" 1.10.0)" "$(row local "$R" 1.9.0)"; check "local scope before user" 1.9.0 "$(found)"
rows "$(row local "$R" 1.9.0)" "$(row local "$R" 1.10.0)"; check "1.10.0 over 1.9.0 in one scope" 1.10.0 "$(found)"
rows "$(row local "$WS/elsewhere" 1.9.0)"; check "another project's install: the files are read" master "$(found)"
rows "$(row local "$R" 0.1.0)"; check "an older task-runner without the script: the files are read" "master $D/scope-01.json" "$(found) $(lock)"
rows "$(row local "$R" 2.0.0)"; check "a script that fails: the files are read, nothing shown" "master $D/scope-01.json|" "$(found) $(lock)|$(cat "$WS/err")"
rows "$(row local "$R" 3.0.0)"; check "an installPath that is gone: the files are read" master "$(found)"
rows "$(row local "$R" 1.9.0)"; mkdir -p "$R/.claude"; printf '{"enabledPlugins":{"ccm-work@mk":false}}' > "$R/.claude/settings.json"
check "disabled in the project: the files are read" master "$(found)"
printf '{"enabledPlugins":{"ccm-work@mk":true}}' > "$R/.claude/settings.local.json"; check "settings.local.json turns it on over settings.json" 1.9.0 "$(found)"
rm -rf "$R/.claude"; printf '{"enabledPlugins":{"ccm-work@mk":false}}' > "$HOME/.claude/settings.json"; check "disabled for the user: the files are read" master "$(found)"
rm "$HOME/.claude/settings.json"; printf '{oops' > "$REGF"; check "a registry that does not parse: the files are read" master "$(found)"
WT="$WS/wt"; g worktree add -q "$WT" -b wt 2>/dev/null; rows "$(row project "$R" 1.9.0)"
check "a git worktree takes the main checkout's project-scope install" 1.9.0 "$(M="$R"; R="$WT"; mkdir -p "$WT/.cc-artifacts/task-runner"; cp "$M/$D/active-run.json" "$WT/$D/"; found)"
rows "$(row local "$R" 1.9.0)"; check "and not its local one" master "$(R="$WT"; found)"

echo "---- run-state.sh: $pass passed, $fail failed ----"
[ "$fail" -eq 0 ]
