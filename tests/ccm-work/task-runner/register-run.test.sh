#!/usr/bin/env bash
# Tests for scripts/register-run.sh, and the pin that every entry route calls it.
#
# Why: registration was prose in /ccm-work:run step 1 only. A handoff that invoked the
# task-execution skill directly ran unregistered, so the review observer, ccm-guard's completion
# clause and the closing gate were all silently off (session retro 2026-10-13, V-19).
set -u
# A runner inside Claude Code carries its own session id; the ownership cases set theirs.
unset CLAUDE_PROJECT_DIR CLAUDE_CODE_SESSION_ID CLAUDE_CONFIG_DIR TASK_RUNNER_STOP_GATE CC_CANDOR_GATE

here=$(cd "$(dirname "$0")" && pwd)
PLUGIN=$(cd "$here/../.." && pwd)
RR="$PLUGIN/scripts/register-run.sh"
command -v jq >/dev/null 2>&1 || { echo "SKIP: jq not available"; exit 0; }
command -v git >/dev/null 2>&1 || { echo "SKIP: git not available"; exit 0; }

rc=0
ok()  { echo "PASS: $1"; }
bad() { echo "FAIL: $1 — $2"; rc=1; }
WS=$(mktemp -d); trap 'rm -rf "$WS"' EXIT
export HOME="$WS/home"; mkdir -p "$HOME"   # the installed-copy fallback must not find the runner's own cache

# The pin: each route a run can start from names the script. A route that registers in prose
# instead is the gap V-19 measured. /ccm-work:run registers on its start page, which run.md names.
grep -q 'skills/task-execution/references/run-start\.md' "$PLUGIN/commands/run.md" \
  && grep -q 'scripts/register-run\.sh' "$PLUGIN/skills/task-execution/references/run-start.md" \
  && ok "run.md's start page, run-start.md, calls scripts/register-run.sh" || bad "run.md's start page calls scripts/register-run.sh" "run.md names no run-start.md, or it has no call"
for f in commands/plan.md skills/task-execution/SKILL.md; do
  grep -q 'scripts/register-run\.sh' "$PLUGIN/$f" \
    && ok "$f calls scripts/register-run.sh" || bad "$f calls scripts/register-run.sh" "no call found"
done
grep -qE '^## Step 1: register the run' "$PLUGIN/skills/task-execution/SKILL.md" \
  && ok "the task-execution skill's step 1 is the registration" || bad "the task-execution skill's step 1 is the registration" "no such heading"
# --tracks registers on the run branch: registered on main first, the sentinel named main, and on
# the run branch the spawn cap asked at #20 and ccm-guard's clause stood down (2026-10-15).
awk '/^\*\*`--tracks/,/^$/' "$PLUGIN/commands/run.md" | tr '\n' ' ' | grep -qE 'establish the run branch first.*register-run\.sh' \
  && ok "run.md --tracks establishes the run branch before registering" \
  || bad "run.md --tracks establishes the run branch before registering" "the paragraph registers first, or names no run branch"
# run.md says its pages are under the plugin root; a bare page name resolves nowhere there.
miss=$(grep -oE '`[^` ]+\.md`' "$PLUGIN/commands/run.md" | tr -d '`' | grep -v '00-INDEX' | sort -u | while IFS= read -r p; do [ -f "$PLUGIN/$p" ] || printf '%s ' "$p"; done)
[ -z "$miss" ] && ok "every page run.md cites resolves under the plugin root" || bad "every page run.md cites resolves under the plugin root" "missing: $miss"

REPO="$WS/repo"; mkdir -p "$REPO/app/Models" "$REPO/.cc-artifacts/taskmaster/tasks/2026-01-01-demo"
git -C "$REPO" init -q -b main && git -C "$REPO" config user.email t@t.t && git -C "$REPO" config user.name t
echo a > "$REPO/a.txt"; git -C "$REPO" add -A && git -C "$REPO" commit -qm init
git -C "$REPO" checkout -q -b feature; echo b >> "$REPO/a.txt"; git -C "$REPO" commit -qam two
HEAD=$(git -C "$REPO" rev-parse HEAD); BASE=$(git -C "$REPO" rev-parse main)
IDX="$REPO/.cc-artifacts/taskmaster/tasks/2026-01-01-demo/00-INDEX.md"; echo '| 01 | x | pending |' > "$IDX"
TR="$REPO/.cc-artifacts/task-runner"; SENT="$TR/active-run.json"
mkdir -p "$TR/bg" "$TR/rv" "$TR/rt"
printf x > "$TR/rv/return-01@code-review.code-reviewer.md"; printf x > "$TR/rt/return-lens-logic@general-purpose.md"; printf '{}' > "$TR/rv/rv-seen-01.json"
printf '{"head":"%s"}' "$HEAD" > "$TR/gate-pass.json"
printf '{}' > "$TR/bg/bg-$HEAD.json"; printf '{}' > "$TR/closed-run.json"

# 1) fresh, from a subdirectory with a cwd-relative index path
out=$(cd "$REPO/app/Models" && bash "$RR" --index ../../.cc-artifacts/taskmaster/tasks/2026-01-01-demo/00-INDEX.md --session s-1 2>&1); r=$?
[ "$r" = 0 ] && ok "registers (exit 0)" || bad "registers (exit 0)" "rc=$r out=<$out>"
got=$(jq -c '[.slug,.base,.branch,.start_sha,.index_path]' "$SENT" 2>/dev/null)
want=$(jq -cn --arg b "$BASE" --arg h "$HEAD" '["2026-01-01-demo",$b,"feature",$h,".cc-artifacts/taskmaster/tasks/2026-01-01-demo/00-INDEX.md"]')
[ "$got" = "$want" ] && ok "active-run.json carries slug, merge-base, branch, start_sha and a root-relative index_path" \
  || bad "active-run.json fields" "got=$got want=$want"
[ "$(jq -r .closer "$SENT" 2>/dev/null)" = close-run.sh ] && ok "active-run.json says close-run.sh closes the run" || bad "active-run.json closer" "$(cat "$SENT")"
[ ! -e "$TR/gate-pass.json" ] && [ ! -e "$TR/bg/bg-$HEAD.json" ] && [ ! -e "$TR/closed-run.json" ] \
  && ok "stale gate-pass, bg-<HEAD> and closed-run records are deleted" || bad "stale records deleted" "$(ls -R "$TR")"
[ ! -e "$TR/rv/return-01@code-review.code-reviewer.md" ] && [ ! -e "$TR/rt/return-lens-logic@general-purpose.md" ] \
  && ok "a fresh registration deletes the earlier run's saved reviewer returns" || bad "a fresh registration deletes saved reviewer returns" "$(ls "$TR/rv" "$TR/rt")"
for d in rv rt bg nc reductions; do [ -d "$TR/$d" ] || bad "creates $d/" "missing"; done
[ "$(cat "$TR/.gitignore" 2>/dev/null)" = '*' ] && ok "creates the record dirs and a self-ignoring .gitignore" || bad ".gitignore" "missing"
[ ! -e "$REPO/app/Models/.claude" ] && [ ! -e "$REPO/app/Models/.cc-artifacts" ] && ok "writes nothing under the shell's subdirectory" || bad "subdir state" "found .claude or .cc-artifacts"
ph=$(jq -c '[.phase,.owner,.session_id]' "$REPO/.cc-artifacts/cc-phase/s-1.json" 2>/dev/null)
[ "$ph" = '["build","ccm-work:run","s-1"]' ] && ok "writes the build phase sentinel under this session's own key" || bad "phase sentinel" "got=$ph"

# 2) resume: the same index on the same branch keeps the registration (its mtime is the record cutoff)
REF="$WS/ref"; touch -t 200101010000 "$REF"; touch -t 200001010000 "$SENT"; before=$(cat "$SENT"); printf '{"head":"%s"}' "$HEAD" > "$TR/gate-pass.json"
printf x > "$TR/rv/return-02@general-purpose.md"
out=$(cd "$REPO" && bash "$RR" --index "$IDX" --session s-2 2>/dev/null)
[ -e "$TR/rv/return-02@general-purpose.md" ] && ok "a resume keeps the run's saved reviewer returns" || bad "resume keeps saved returns" "deleted"
[ "$(cat "$SENT")" = "$before" ] && [ -z "$(find "$SENT" -newer "$REF")" ] && [ -e "$TR/gate-pass.json" ] \
  && ok "a second call for the same run resumes it untouched" || bad "resume" "out=<$out>"
case "$out" in resumed*) ok "says it resumed" ;; *) bad "says it resumed" "out=<$out>" ;; esac
[ "$(jq -r '.phase + "|" + .session_id' "$REPO/.cc-artifacts/cc-phase/s-2.json" 2>/dev/null)" = "build|s-2" ] \
  && [ "$(jq -r .session_id "$REPO/.cc-artifacts/cc-phase/s-1.json" 2>/dev/null)" = s-1 ] \
  && ok "a resume writes the new session its own build sentinel and leaves the first session's" \
  || bad "resume phase sentinel" "$(ls "$REPO/.cc-artifacts/cc-phase" 2>/dev/null | tr '\n' ' ')"

# 3) --fresh, and a different list, both register anew
rm -rf "$REPO/.cc-artifacts/cc-phase"
err=$(cd "$REPO" && bash "$RR" --index "$IDX" --fresh 2>&1 >/dev/null); r=$?
[ -n "$(find "$SENT" -newer "$REF")" ] && [ ! -e "$TR/gate-pass.json" ] && ok "--fresh registers anew" || bad "--fresh" "sentinel not rewritten"
[ "$r" = 0 ] && [ -z "$(ls "$REPO/.cc-artifacts/cc-phase" "$REPO/.claude/cc-phase" 2>/dev/null)" ] && [ ! -e "$REPO/.claude/cc-phase.json" ] \
  && ok "no --session: registers, and writes no phase sentinel any session would read" || bad "no --session phase" "rc=$r $(ls -a "$REPO/.cc-artifacts")"
case "$err" in *"no --session"*) ok "no --session: says no sentinel was written" ;; *) bad "no --session notice" "err=<$err>" ;; esac
touch -t 200001010000 "$SENT"
(cd "$REPO" && bash "$RR" --slug inline-fixes >/dev/null 2>&1)
[ "$(jq -r '.slug + "|" + (.index_path // "none")' "$SENT")" = "inline-fixes|none" ] && ok "another list (an inline one) registers anew, without index_path" \
  || bad "inline list" "$(cat "$SENT")"

# 3b) an inline run never resumes: two flagless calls share the default slug `run`, and a match
# would hand the second run the first one's card records
for args in "" "--slug inline-fixes"; do
  (cd "$REPO" && bash "$RR" $args >/dev/null 2>&1); touch -t 200001010000 "$SENT"
  out=$(cd "$REPO" && bash "$RR" $args 2>/dev/null)
  case "$out" in registered*) [ -n "$(find "$SENT" -newer "$REF")" ] && ok "a second inline call (${args:-no flags}) registers anew" \
      || bad "inline re-register (${args:-no flags})" "sentinel not rewritten" ;;
    *) bad "inline re-register (${args:-no flags})" "out=<$out>" ;; esac
done

# 3c) env-notes.md: seeded once with the .env rule, then the run's own, kept across registrations
grep -q 'Never read, grep or print `.env`' "$TR/env-notes.md" 2>/dev/null \
  && ok "seeds env-notes.md with the never-read-.env rule" || bad "seeds env-notes.md" "$(cat "$TR/env-notes.md" 2>&1)"
printf -- '- host node: /opt/node/bin\n' >> "$TR/env-notes.md"
(cd "$REPO" && bash "$RR" --index "$IDX" --fresh >/dev/null 2>&1)
grep -q 'host node' "$TR/env-notes.md" && ok "a fresh registration keeps the notes a run added" || bad "env-notes kept" "$(cat "$TR/env-notes.md")"

# 3d) a tag with the branch's name made --abbrev-ref record `heads/feature`, so every reader that
# asks git for the branch name read the run as another branch's
git -C "$REPO" tag feature
(cd "$REPO" && bash "$RR" --index "$IDX" --fresh >/dev/null 2>&1)
[ "$(jq -r .branch "$SENT")" = feature ] && ok "a tag named like the branch: the sentinel still names branch feature" \
  || bad "a tag named like the branch: the sentinel still names branch feature" "branch=$(jq -r .branch "$SENT")"
git -C "$REPO" tag -d feature >/dev/null
# 3e) symbolic-ref failing with an exit other than 1 (dubious ownership, a broken git env) is not a
# detached head: recording `HEAD` there made every reader stand the run down once git worked again.
SHIM="$WS/shim"; mkdir -p "$SHIM"
printf '#!/bin/sh\nfor a in "$@"; do [ "$a" = symbolic-ref ] && exit 128; done\nexec %s "$@"\n' "$(command -v git)" > "$SHIM/git"; chmod +x "$SHIM/git"
(cd "$REPO" && PATH="$SHIM:$PATH" bash "$RR" --index "$IDX" --fresh >/dev/null 2>&1)
[ "$(jq -r .branch "$SENT")" = "" ] && ok "symbolic-ref exiting 128: the sentinel names no branch" \
  || bad "symbolic-ref exiting 128: the sentinel names no branch" "branch=$(jq -r .branch "$SENT")"
git -C "$REPO" checkout -q --detach
(cd "$REPO" && bash "$RR" --index "$IDX" --fresh >/dev/null 2>&1)
[ "$(jq -r .branch "$SENT")" = HEAD ] && ok "a detached head is recorded as HEAD" || bad "a detached head is recorded as HEAD" "branch=$(jq -r .branch "$SENT")"
git -C "$REPO" checkout -q feature
(cd "$REPO" && bash "$RR" --index "$IDX" --fresh >/dev/null 2>&1)

# 3f) an installed copy sits at <cache>/<marketplace>/<plugin>/<version>/, where the dev-tree sibling
# never exists, and `find | sort -V` over full paths sorts by marketplace name first (2026-10-31).
CACHE="$HOME/.claude/plugins/cache"; INST="$CACHE/cc-plugins-marketplace/ccm-work/0.49.10/scripts"
mkdir -p "$INST" "$CACHE/lonely/ccm-work/1.0.0/scripts"
cp "$RR" "$PLUGIN/scripts/phase.sh" "$INST/"; cp "$RR" "$PLUGIN/scripts/phase.sh" "$CACHE/lonely/ccm-work/1.0.0/scripts/"
for v in zz-other/taskmaster/9.9.9 zz-other/ccm-work/9.9.9 cc-plugins-marketplace/taskmaster/0.50.6 cc-plugins-marketplace/taskmaster/0.50.10 cc-plugins-marketplace/ccm-work/0.50.6; do
  mkdir -p "$CACHE/$v/scripts"; printf '#!/bin/sh\necho %s > "%s"\n' "$v" "$WS/picked" > "$CACHE/$v/scripts/phase-sentinel.sh"
done
# PATH without claude: a directory holding it is replaced by links to everything else in it, so a jq or git beside it stays.
NOCLI=$(printf '%s' "$PATH" | tr ':' '\n' | { n=0; while IFS= read -r d || [ -n "$d" ]; do
  if [ -x "$d/claude" ]; then n=$((n + 1)); s="$WS/nocli$n"; mkdir -p "$s"
    for e in "$d"/*; do [ "${e##*/}" = claude ] || ln -s "$e" "$s/" 2>/dev/null; done; printf '%s:' "$s"
  else printf '%s:' "$d"; fi; done; }); NOCLI=${NOCLI%:}
pick() { rm -f "$WS/picked"; (cd "$REPO" && PATH="$1" bash "$2" --index "$IDX" --fresh --session s-p >/dev/null 2>"$WS/err"); cat "$WS/picked" 2>/dev/null; }
if PATH="$NOCLI" command -v claude >/dev/null 2>&1; then bad "installed copy, no CLI" "claude still on the filtered PATH"
else
  got=$(pick "$NOCLI" "$INST/register-run.sh")
  [ "$got" = cc-plugins-marketplace/taskmaster/0.50.10 ] && ok "installed, no CLI: runs its own marketplace's newest taskmaster, not another marketplace's" \
    || bad "installed, no CLI: runs its own marketplace's newest taskmaster" "picked=<$got>"
  got=$(pick "$NOCLI" "$CACHE/lonely/ccm-work/1.0.0/scripts/register-run.sh")
  [ "$got" = zz-other/taskmaster/9.9.9 ] && grep -q 'may not be the copy' "$WS/err" \
    && ok "no taskmaster in its own marketplace: the cache-wide copy runs and stderr says it may not be the loaded one" \
    || bad "cache-wide fallback says so on stderr" "picked=<$got> err=<$(cat "$WS/err")>"
fi
STUB="$WS/stub"; mkdir -p "$STUB"
jq -n --arg z "$CACHE/zz-other/ccm-work/9.9.9" --arg c "$CACHE/cc-plugins-marketplace/ccm-work/0.50.6" '[
  {id:"ccm-work@zz-other",enabled:true,scope:"project",projectPath:"/elsewhere",installPath:$z},
  {id:"ccm-work@zz-other",enabled:false,scope:"user",installPath:$z},
  {id:"ccm-work@cc-plugins-marketplace",enabled:true,scope:"user",installPath:$c}]' > "$WS/list.json"
printf '#!/bin/sh\n[ "$*" = "plugin list --json" ] && cat "%s"\n' "$WS/list.json" > "$STUB/claude"; chmod +x "$STUB/claude"
got=$(pick "$STUB:$NOCLI" "$INST/register-run.sh")
[ "$got" = cc-plugins-marketplace/ccm-work/0.50.6 ] && ok "installed, with the CLI: runs the enabled install's installPath, not the newest on disk or another project's" \
  || bad "installed, with the CLI: runs the enabled install's installPath" "picked=<$got>"
# A writer that exits 0 without the per-session file (these stubs write none, as a taskmaster before 0.56.0 would): phase.sh's
# fallback writes it and says so, as register-run itself did before phase.sh.
[ "$(jq -r '.phase + "|" + .session_id' "$REPO/.cc-artifacts/cc-phase/s-p.json" 2>/dev/null)" = "build|s-p" ] && grep -q 'wrote no per-session sentinel' "$WS/err" \
  && ok "a writer that exits 0 without the per-session file: the fallback writes it and says so on stderr" \
  || bad "a writer that writes nothing: the fallback writes it" "err=<$(cat "$WS/err")> files=<$(ls -a "$REPO/.cc-artifacts/cc-phase" 2>/dev/null | tr '\n' ' ')>"
# taskmaster not installed: the registry lists no taskmaster (the stub copies above stay in the cache), so no writer runs and
# the fallback writes the build sentinel, silently, as register-run's own hand-write did before phase.sh.
jq -n '{version: 2, plugins: {"ccm-code@cc-plugins-marketplace": [{scope: "user", installPath: "unused"}]}}' > "$HOME/.claude/plugins/installed_plugins.json"
rm -f "$WS/picked"; out=$(cd "$REPO" && PATH="$NOCLI" bash "$INST/register-run.sh" --index "$IDX" --fresh --session s-n 2>"$WS/err"); r=$?
[ "$r" = 0 ] && [ ! -s "$WS/err" ] && [ ! -e "$WS/picked" ] && [ "$(jq -r '.phase + "|" + .owner + "|" + .session_id' "$REPO/.cc-artifacts/cc-phase/s-n.json" 2>/dev/null)" = "build|ccm-work:run|s-n" ] \
  && case "$out" in registered*) true ;; *) false ;; esac \
  && ok "taskmaster not installed: registers (exit 0), the fallback writes the build sentinel, nothing on stderr" \
  || bad "taskmaster not installed" "rc=$r out=<$out> err=<$(cat "$WS/err")> picked=<$(cat "$WS/picked" 2>/dev/null)> files=<$(ls -a "$REPO/.cc-artifacts/cc-phase" 2>/dev/null | tr '\n' ' ')>"
rm -f "$HOME/.claude/plugins/installed_plugins.json"

# 5) ownership (0.56.0): the run names the session that registered it, the one ccm-guard's Stop gate holds. Before it, a
# second session in the repo was held by a run it never registered and told the run file might be left over.
own() { jq -r '.session_id // "none"' "$SENT" 2>/dev/null; }
(cd "$REPO" && CLAUDE_CODE_SESSION_ID=sess-A bash "$RR" --index "$IDX" --fresh --session typed-by-model >/dev/null 2>&1)
[ "$(own)" = sess-A ] && ok "a fresh registration records the host's CLAUDE_CODE_SESSION_ID as owner, not the --session argument" \
  || bad "fresh registration records the owner" "$(cat "$SENT")"
touch -t 200001010000 "$SENT"; before=$(cat "$SENT")
out=$(cd "$REPO" && CLAUDE_CODE_SESSION_ID=sess-A bash "$RR" --index "$IDX" 2>/dev/null)
[ "$(cat "$SENT")" = "$before" ] && [ -z "$(find "$SENT" -newer "$REF")" ] && case "$out" in resumed*) ! grep -q 'now owned' <<<"$out" ;; *) false ;; esac \
  && ok "the owner's own resume leaves the run untouched and claims nothing" || bad "owner's resume" "out=<$out> $(cat "$SENT")"
out=$(cd "$REPO" && CLAUDE_CODE_SESSION_ID=sess-B bash "$RR" --index "$IDX" 2>/dev/null)
[ "$(own)" = sess-B ] && [ -z "$(find "$SENT" -newer "$REF")" ] \
  && [ "$(jq -cS 'del(.session_id)' "$SENT")" = "$(jq -cS 'del(.session_id)' <<<"$before")" ] && grep -q 'now owned by this session' <<<"$out" \
  && ok "a resume from another session re-claims the run, keeping its mtime and every other field" \
  || bad "a resume from another session re-claims the run" "out=<$out> mtime-moved=<$(find "$SENT" -newer "$REF")> $(cat "$SENT")"
(cd "$REPO" && bash "$RR" --index "$IDX" --session s-9 >/dev/null 2>&1)
[ "$(own)" = none ] && [ -z "$(find "$SENT" -newer "$REF")" ] \
  && ok "a resume with no host session id drops the owner, so every session is held as before" || bad "resume without a session id" "$(cat "$SENT")"
(cd "$REPO" && CLAUDE_CODE_SESSION_ID='a"b c' bash "$RR" --index "$IDX" --fresh >/dev/null 2>&1)
[ "$(own)" = none ] && jq empty "$SENT" 2>/dev/null && ok "a session id outside [A-Za-z0-9._-] records no owner" || bad "malformed session id" "$(cat "$SENT")"
(cd "$REPO" && bash "$RR" --index "$IDX" --fresh --session s-1 >/dev/null 2>&1)
[ "$(jq -r 'has("session_id")' "$SENT")" = false ] && ok "with no host session id a fresh run names no owner (the pre-0.56.0 shape)" \
  || bad "no host session id" "$(cat "$SENT")"

# 6) a run registered before 2026-11-14 sits in .claude/task-runner/ with its index under taskmaster-docs/: the next call copies the dir
# once, mtimes kept and iso/ (git worktrees) left out, resumes from the copy and leaves the old dir as it was; a sentinel this session
# left in .claude/cc-phase/ stays for phase-sentinel.sh's clear, which removes it with the new one.
L="$WS/legacy"; mkdir -p "$L/taskmaster-docs/tasks/old-run" "$L/.claude/task-runner/rv" "$L/.claude/task-runner/iso/bg.1/tree" "$L/.claude/cc-phase"
git -C "$L" init -q -b feature && git -C "$L" config user.email t@t.t && git -C "$L" config user.name t
echo a > "$L/a.txt"; git -C "$L" add a.txt && git -C "$L" commit -qm init
LI="$L/taskmaster-docs/tasks/old-run/00-INDEX.md"; echo '| 01 | x | pending |' > "$LI"
LH=$(git -C "$L" rev-parse HEAD)
printf '{"slug":"old-run","base":"%s","branch":"feature","start_sha":"%s","index_path":"taskmaster-docs/tasks/old-run/00-INDEX.md"}\n' "$LH" "$LH" > "$L/.claude/task-runner/active-run.json"
printf '{"id":"01","dispatched":true}\n' > "$L/.claude/task-runner/rv/rv-seen-01.json"
printf '# Run environment notes\n- host node: /opt/node/bin\n' > "$L/.claude/task-runner/env-notes.md"
printf '{"phase":"build","session_id":"s-l"}\n' > "$L/.claude/cc-phase/s-l.json"
find "$L/.claude" -exec touch -t 200001010000 {} +
old=$(cd "$L/.claude/task-runner" && find . -type f -exec cksum {} + | sort)
out=$(cd "$L" && bash "$RR" --index "$LI" --session s-l 2>/dev/null); r=$?
LT="$L/.cc-artifacts/task-runner"
case "$out" in resumed*) [ "$r" = 0 ] && ok "a run registered under .claude/task-runner/ resumes, its taskmaster-docs/ index_path matching" ;;
  *) bad "legacy resume" "rc=$r out=<$out>" ;; esac
[ -f "$LT/rv/rv-seen-01.json" ] && grep -q 'host node' "$LT/env-notes.md" && [ ! -e "$LT/iso" ] && [ -z "$(find "$LT/active-run.json" -newer "$REF")" ] \
  && ok "its records and notes are copied to .cc-artifacts/task-runner/ with the registration's mtime, iso/ left out" || bad "legacy copy" "$(ls -AR "$LT" 2>&1)"
[ "$(cd "$L/.claude/task-runner" && find . -type f -exec cksum {} + | sort)" = "$old" ] && [ -z "$(find "$L/.claude/task-runner" -newer "$REF")" ] \
  && ok "the old .claude/task-runner/ is left as it was" || bad "legacy dir untouched" "$(find "$L/.claude/task-runner" -newer "$REF")"
[ "$(jq -r .phase "$L/.cc-artifacts/cc-phase/s-l.json" 2>/dev/null)" = build ] && [ -e "$L/.claude/cc-phase/s-l.json" ] && [ -z "$(find "$L/.claude/cc-phase/s-l.json" -newer "$REF")" ] \
  && ok "the session's sentinel is written under .cc-artifacts/cc-phase/; register-run leaves its .claude/cc-phase/ copy to the writer's clear" \
  || bad "legacy sentinel" "$(ls -A "$L/.claude/cc-phase" "$L/.cc-artifacts/cc-phase" 2>&1)"
(cd "$L" && bash "$PLUGIN/scripts/phase.sh" clear --session s-l >/dev/null 2>&1)
[ ! -e "$L/.claude/cc-phase/s-l.json" ] && [ ! -e "$L/.cc-artifacts/cc-phase/s-l.json" ] \
  && ok "phase.sh clear removes the session's sentinel at both paths" || bad "phase.sh clear" "$(ls -A "$L/.claude/cc-phase" "$L/.cc-artifacts/cc-phase" 2>&1)"

# 7) two registrations at once: each writes active-run.json through a temp file of its own beside it, so neither writes
# through a name the other (or anything planted there) holds, and a reader never sees half a file.
printf keep > "$WS/victim"; rm -f "$SENT"; ln -s "$WS/victim" "$SENT.tmp"
(cd "$REPO" && bash "$RR" --index "$IDX" --fresh >/dev/null 2>&1); r=$?
[ "$r" = 0 ] && [ "$(cat "$WS/victim")" = keep ] && [ -L "$SENT.tmp" ] && [ ! -L "$SENT" ] && jq -e .start_sha "$SENT" >/dev/null 2>&1 \
  && ok "a file already at active-run.json.tmp is neither written through nor renamed into place" \
  || bad "fixed temp name" "rc=$r victim=<$(cat "$WS/victim")> sent=<$(ls -l "$SENT" 2>&1)>"
rm -f "$SENT.tmp"
for i in 1 2 3 4 5 6 7 8 9 10 11 12; do
  (cd "$REPO" && bash "$RR" --index "$IDX" --fresh --session "s-c$i" >/dev/null 2>"$WS/err-c$i"; echo $? > "$WS/rc-c$i") &
done
wait
bad_rc=""; for i in 1 2 3 4 5 6 7 8 9 10 11 12; do [ "$(cat "$WS/rc-c$i")" = 0 ] || bad_rc="$bad_rc s-c$i:$(cat "$WS/rc-c$i") $(cat "$WS/err-c$i")"; done
bad_ph=""; for i in 1 2 3 4 5 6 7 8 9 10 11 12; do [ "$(jq -r .session_id "$REPO/.cc-artifacts/cc-phase/s-c$i.json" 2>/dev/null)" = "s-c$i" ] || bad_ph="$bad_ph s-c$i"; done
[ -z "$bad_rc" ] && [ -z "$bad_ph" ] && jq -e .start_sha "$SENT" >/dev/null 2>&1 && [ -z "$(ls -A "$TR" | grep '^\.active-run\.')" ] \
  && ok "twelve registrations at once: each exits 0, active-run.json parses, each session's sentinel is whole, no temp file is left" \
  || bad "concurrent registrations" "rc:$bad_rc sentinels:$bad_ph left:<$(ls -A "$TR" | grep '^\.active-run\.' | tr '\n' ' ')>"

# 7b) the file keeps the mode a plain redirect gives (mktemp's is 0600), and a registration ended between its temp file and the
# rename leaves no temp file behind: the mv here is a shim that sends the script TERM, as a Ctrl-C or a timeout would.
(cd "$REPO" && umask 027 && bash "$RR" --index "$IDX" --fresh >/dev/null 2>&1)
check_mode=$(ls -l "$SENT" | cut -c1-10)
[ "$check_mode" = "-rw-r-----" ] && ok "active-run.json is written with the umask's mode (027: -rw-r-----)" || bad "umask mode" "got $check_mode"
KILLMV="$WS/killmv"; mkdir -p "$KILLMV"; printf '#!/bin/sh\nkill -TERM "$PPID"\nsleep 2\nexit 1\n' > "$KILLMV/mv"; chmod +x "$KILLMV/mv"
(cd "$REPO" && PATH="$KILLMV:$PATH" bash "$RR" --index "$IDX" --fresh >/dev/null 2>&1); r=$?
[ "$r" = 143 ] && [ -z "$(ls -A "$TR" | grep '^\.active-run\.')" ] && jq -e .start_sha "$SENT" >/dev/null 2>&1 \
  && ok "a registration ended by TERM before its rename exits 143, leaves no temp file, and the last active-run.json stands" \
  || bad "TERM before the rename" "rc=$r left:<$(ls -A "$TR" | grep '^\.active-run\.' | tr '\n' ' ')>"

# 8) the no-gate line (0.68.17): a run nothing will hold at its close says so in one stderr line, and says nothing when that cannot
# be told. The installed copy of § 3f runs here: beside a source checkout's candor the script reads candor as enabled.
if [ -e /etc/claude-code/managed-settings.json ] || [ -e "/Library/Application Support/ClaudeCode/managed-settings.json" ]; then
  echo "SKIP: this machine has managed settings, which the script reads last; the no-gate cases are NOT exercised"
else
NG="$WS/ng"; NGC="$NG/cfg"; mkdir -p "$NGC" "$REPO/.claude" "$NG/bin"
PS="$REPO/.claude/settings.json"; PL="$REPO/.claude/settings.local.json"; US="$NGC/settings.json"
ep() { printf '{"enabledPlugins":{"ccm-work@m":true%s}}' "$1"; }   # ep <more keys> - settings that name this task-runner as on
# ng [VAR=value...] - registers anew with the installed copy, no CLI unless NGP says otherwise; NL is the no-gate line(s), NR the exit.
ng() { ngin . "$@"; }
ngin() { local in="$1"; shift; (cd "$REPO/$in" && CLAUDE_CONFIG_DIR="$NGC" PATH="$NGP" env "$@" bash "$INST/register-run.sh" --index "$IDX" $NGA >"$NG/out" 2>"$NG/err"); NR=$?; NL=$(grep 'nothing checks' "$NG/err"); }
said() { [ "$NR" = 0 ] && [ "$(grep -c . <<<"$NL")" = 1 ] && grep -q -- "$2" <<<"$NL" && ok "$1" || bad "$1" "rc=$NR err=<$(cat "$NG/err")>"; }
silent() { [ "$NR" = 0 ] && [ -z "$NL" ] && ok "$1" || bad "$1" "rc=$NR err=<$(cat "$NG/err")>"; }
clean() { rm -f "$US" "$PS" "$PL"; }
NGP=$NOCLI; NGA=--fresh; NOT='ccm-guard is not enabled here, so nothing checks this run.s close; install it with'

clean; ep '' > "$US"; ng; said "candor not installed: the registration says nothing checks its close, and how to install it" "$NOT .claude plugin install ccm-guard@"
grep -q '^registered' "$NG/out" && ! grep -q 'nothing checks' "$NG/out" && ok "the no-gate line is stderr; stdout still says registered" || bad "the line's stream" "out=<$(cat "$NG/out")>"
clean; ep ',"ccm-guard@m":true' > "$US"; ng; silent "candor enabled for the user: no line"
clean; ep ',"ccm-guard@m":true' > "$US"; ep ',"ccm-guard@m":false' > "$PL"; ng; said "candor enabled for the user, off in settings.local.json: not enabled" "$NOT"
clean; ep ',"ccm-guard@m":true' > "$US"; ep ',"ccm-guard@m":false' > "$PS"; ng; said "candor enabled for the user, off in the project's settings.json: not enabled" "$NOT"
clean; ep ',"ccm-guard@m":false' > "$US"; ep ',"ccm-guard@m":false' > "$PS"; ep ',"ccm-guard@m":true' > "$PL"; ng; silent "candor off for user and project, on in settings.local.json: local wins, no line"
clean; ep ',"ccm-guard@m":false' > "$US"; ep ',"ccm-guard@m":true' > "$PS"; ng; silent "candor off for the user, on for the project: no line"
clean; ep '' > "$US"; mkdir -p "$HOME/.claude"; ep ',"ccm-guard@m":true' > "$HOME/.claude/settings.json"; ng
said "CLAUDE_CONFIG_DIR's settings are read, not HOME's" "$NOT"
clean; ep ',"ccm-guard@m":false' > "$HOME/.claude/settings.json"; ng -u CLAUDE_CONFIG_DIR; said "with no CLAUDE_CONFIG_DIR, HOME's .claude/settings.json is read" "$NOT"; rm -f "$HOME/.claude/settings.json"
clean; printf '{"enabledPlugins":{"ccm-guard@m":false}}' > "$US"; ng; said "settings that name candor as off and not ccm-work: not enabled" "$NOT"
# the session may have started in a subdirectory: the host then reads that directory's settings.json, not the top's
clean; ep '' > "$US"; mkdir -p "$REPO/app/.claude"; ep ',"ccm-guard@m":true' > "$REPO/app/.claude/settings.local.json"; ngin app; silent "run from a subdirectory whose own settings enable ccm-guard: no line"
rm -rf "$REPO/app/.claude"; ngin app; said "run from a subdirectory, candor enabled nowhere: not enabled" "$NOT"
clean; ep ',"ccm-guard@m":true' > "$US"; ep ',"ccm-guard@m":false' > "$PS"; ngin app; silent "run from a subdirectory, off only in the top's settings.json, which a session started there does not read: no line"
clean; ep '' > "$US"; ep ',"ccm-guard@m":true' > "$PL"; git -C "$REPO" worktree add -q --detach "$NG/wt"
(cd "$NG/wt" && CLAUDE_CONFIG_DIR="$NGC" PATH="$NOCLI" bash "$INST/register-run.sh" >/dev/null 2>"$NG/err"); NR=$?; NL=$(grep 'nothing checks' "$NG/err")
silent "a git worktree: the main checkout's settings.local.json enables candor there too"; git -C "$REPO" worktree remove --force "$NG/wt"

# switched off
clean; ep ',"ccm-guard@m":true' > "$US"
ng TASK_RUNNER_STOP_GATE=off; said "candor enabled, TASK_RUNNER_STOP_GATE=off: the line names that switch" 'switched off by TASK_RUNNER_STOP_GATE=off, so nothing checks'
ng CC_CANDOR_GATE=off; said "candor enabled, CC_CANDOR_GATE=off: the line names that switch" 'switched off by CC_CANDOR_GATE=off, so nothing checks'
ng CC_CANDOR_GATE=off TASK_RUNNER_STOP_GATE=off; said "both switches off: both are named, in one line" 'by CC_CANDOR_GATE=off and TASK_RUNNER_STOP_GATE=off, so'
ng TASK_RUNNER_STOP_GATE=warn CC_CANDOR_GATE=warn; silent "a switch at warn still checks: no line"
printf '{"enabledPlugins":{"ccm-guard@m":true},"pluginConfigs":{"ccm-guard@m":{"options":{"task_runner_stop_gate":"off"}}}}' > "$US"
ng; said "the saved /config option off: the line names the option" 'switched off by its /config option task_runner_stop_gate = off'
ng TASK_RUNNER_STOP_GATE=block; silent "the variable beats the saved option: no line"
printf '{"enabledPlugins":{"ccm-guard@m":true},"pluginConfigs":{"ccm-guard@m":{"options":{"cc_candor_gate":"off"}}}}' > "$US"
ng; said "the whole gate's saved option off: the line names it" 'switched off by its /config option cc_candor_gate = off'
printf '{"enabledPlugins":{"ccm-guard@m":true},"pluginConfigs":{"ccm-guard@inline":{"options":{"task_runner_stop_gate":"off"}}}}' > "$US"; ng; silent "an option saved for another candor id than the enabled one: no line"
clean; ep ',"ccm-guard@m":true' > "$US"; printf '{"pluginConfigs":{"ccm-guard@m":{"options":{"task_runner_stop_gate":"off"}}}}' > "$PS"; ng; silent "an option in the project's settings, which the host does not read: no line"
clean; ep '' > "$US"; ng TASK_RUNNER_STOP_GATE=off; said "candor not enabled with a switch off: the line says not enabled" "$NOT"

# cannot be told: silence
clean; ng; silent "no settings file and no CLI: no line"
clean; printf '{"enabledPlugins":{"other@m":true}}' > "$US"; ng; silent "settings naming neither candor nor ccm-work: no line"
clean; ep '' > "$US"; printf '{"enabledPlugins":' > "$PL"; ng; silent "a settings file that does not parse: no line"
# without <cmd> <PATH> - that PATH with <cmd> left out, as NOCLI above leaves claude out.
without() { printf '%s' "$2" | tr ':' '\n' | { n=0; while IFS= read -r d || [ -n "$d" ]; do
  if [ -x "$d/$1" ]; then n=$((n + 1)); s="$NG/no-$1$n"; mkdir -p "$s"
    ln -s "$d"/* "$s/" 2>/dev/null; rm -f "${s:?}/$1"; printf '%s:' "$s"
  else printf '%s:' "$d"; fi; done; } | sed 's/:$//'; }
clean; ep '' > "$US"; NGP=$(without jq "$NOCLI"); ng; silent "no jq: registers, no line"

# the CLI, under a 10 s timeout, wins over the settings files
cli() { printf '#!/bin/sh\ntouch "%s"\n%s\n' "$NG/called" "$1" > "$NG/bin/claude"; chmod +x "$NG/bin/claude"; }
rows() { cli "[ \"\$*\" = 'plugin list --json' ] && echo '$1'"; }
NGP="$NG/bin:$NOCLI"
clean; ep ',"ccm-guard@m":true' > "$US"; rows '[{"id":"ccm-work@m","enabled":true}]'; ng; said "the CLI lists no ccm-guard: not enabled, whatever the settings say" "$NOT"
clean; rows '[{"id":"ccm-guard@m","enabled":false}]'; ng; said "the CLI lists the user's candor as off: not enabled" "$NOT"
tr_on='{"id":"ccm-work@m","enabled":true}'
rows '['"$tr_on"',{"id":"ccm-guard@m","enabled":false,"scope":"local","projectPath":"/elsewhere"}]'; ng; said "candor off here, installed for another project: not enabled" "$NOT"
rows '['"$tr_on"',{"id":"ccm-guard@m","enabled":false,"scope":"local","projectPath":"'"$(cd "$REPO" && pwd -P)"'"}]'; ng; said "candor installed for this project and off: not enabled" "$NOT"
for p in "$(cd "$REPO" && pwd -P)/app" "$(cd "$WS" && pwd -P)"; do
  rows '['"$tr_on"',{"id":"ccm-guard@m","enabled":false,"scope":"local","projectPath":"'"$p"'"}]'; ng; silent "candor installed in ${p##*/}, a directory above or below this one the session may have started in: no line"
done
clean; ep ',"ccm-guard@m":false' > "$US"; rows '[{"id":"ccm-guard@m","enabled":false,"scope":"local"},{"id":"ccm-guard@m","enabled":true}]'; ng; silent "the CLI lists an enabled ccm-guard: no line"
clean; rows '[{"id":"ccm-guard@m","enabled":false,"scope":"local","projectPath":"/elsewhere"},{"id":"ccm-work@m","enabled":false,"scope":"local","projectPath":"/elsewhere"}]'; ng; silent "the CLI lists candor and task-runner off, for another project only, and no settings: no line"
rows '[{"id":"x@m","enabled":true}]'; clean; ng; silent "a CLI list naming neither, and no settings: no line"
clean; ep '' > "$US"; cli 'echo oops; exit 1'; ng; said "a CLI that fails: the settings files decide" "$NOT"
REALT=$(PATH="$NOCLI" command -v timeout || true)
if [ -n "$REALT" ]; then
  cli 'sleep 60'; printf '#!/bin/sh\necho "$1" > "%s"; shift\nexec "%s" 1 "$@"\n' "$NG/cap" "$REALT" > "$NG/bin/timeout"; chmod +x "$NG/bin/timeout"
  t0=$(date +%s); ng; t1=$(date +%s)
  said "a hung CLI: the settings files decide" "$NOT"
  [ "$(cat "$NG/cap" 2>/dev/null)" = 10 ] && [ $((t1 - t0)) -lt 30 ] && ok "the CLI runs under a 10 s timeout" || bad "the CLI's timeout" "cap=<$(cat "$NG/cap" 2>/dev/null)> took $((t1 - t0)) s"
  rm -f "$NG/bin/timeout"
else echo "SKIP: no timeout here, the hung-CLI case is NOT exercised"; fi
rows '[{"id":"ccm-guard@m","enabled":true}]'; NGP="$NG/bin:$(without perl "$(without gtimeout "$(without timeout "$NOCLI")")")"; rm -f "$NG/called"; ng
[ ! -e "$NG/called" ] && said "no timeout tool and no perl: the CLI is never called, the settings files decide" "$NOT" || bad "the CLI without a timeout" "it ran: $NL"
if command -v perl >/dev/null 2>&1; then
  NGP="$NG/bin:$(without gtimeout "$(without timeout "$NOCLI")")"; clean; ep '' > "$US"; rm -f "$NG/called"; ng
  [ -e "$NG/called" ] && silent "no timeout tool but perl: the CLI runs under perl's alarm, and its enabled candor means no line" || bad "the perl arm" "the CLI did not run"
else echo "SKIP: no perl here, the perl arm is NOT exercised"; fi
NGP=$NOCLI

# once per registration
clean; ep '' > "$US"; NGA=--fresh; ng CLAUDE_CODE_SESSION_ID=ng-A; NGA=""; ng CLAUDE_CODE_SESSION_ID=ng-A; silent "the owner's own resume does not say it again"
ng CLAUDE_CODE_SESSION_ID=ng-B; said "a resume that takes the run over says it to the new session" "$NOT"
NGA=""; ng; said "a resume with no session id, which drops the other session's ownership, says it" "$NOT"
NGA=--fresh; clean
if [ -f "$PLUGIN/../../../ccm-guard/parts/candor/hooks/gate.sh" ]; then
  ep '' > "$US"; (cd "$REPO" && CLAUDE_CONFIG_DIR="$NGC" PATH="$NOCLI" bash "$RR" --index "$IDX" --fresh >/dev/null 2>"$NG/err"); NR=$?; NL=$(grep 'nothing checks' "$NG/err")
  silent "a source checkout with candor beside it (--plugin-dir): no line"
  (cd "$REPO" && CLAUDE_CONFIG_DIR="$NGC" PATH="$NOCLI" TASK_RUNNER_STOP_GATE=off bash "$RR" --index "$IDX" --fresh >/dev/null 2>"$NG/err"); NR=$?; NL=$(grep 'nothing checks' "$NG/err")
  said "a source checkout with candor beside it, TASK_RUNNER_STOP_GATE=off: the switch is named" 'switched off by TASK_RUNNER_STOP_GATE=off'; clean
fi
fi

# 4) refusals
(cd "$REPO" && bash "$RR" --index nope/00-INDEX.md >/dev/null 2>&1); r=$?
[ "$r" = 3 ] && ok "an index that does not exist is a usage error (3)" || bad "missing index" "rc=$r"
mkdir -p "$WS/plain"; (cd "$WS/plain" && bash "$RR" >/dev/null 2>"$WS/err"); r=$?
[ "$r" = 5 ] && ok "outside a git work tree exits 5" || bad "outside git" "rc=$r"
grep -q 'not inside a git work tree; run .git init. here and make a first commit' "$WS/err" && ok "outside a git work tree: the message names the fix" || bad "outside git names the fix" "err=<$(cat "$WS/err")>"
git init -q "$WS/plain"; (cd "$WS/plain" && bash "$RR" >/dev/null 2>"$WS/err"); r=$?
[ "$r" = 5 ] && [ "$(cat "$WS/err")" = "register-run: no commit at HEAD" ] && ok "a repository with no commit exits 5 and says so" || bad "no commit" "rc=$r err=<$(cat "$WS/err")>"
git init -q --bare "$WS/bare"; mkdir -p "$WS/broken"; echo "gitdir: $WS/gone" > "$WS/broken/.git"
for d in plain/.git bare broken; do
  (cd "$WS/$d" && bash "$RR" >/dev/null 2>"$WS/err"); r=$?
  [ "$r" = 5 ] && [ "$(cat "$WS/err")" = "register-run: not inside a git work tree" ] && ok "$d (a git directory, a bare repository, a broken worktree link) exits 5 without advising git init" || bad "$d: no git init advice" "rc=$r err=<$(cat "$WS/err")>"
done
# CI's runner trusts every directory in /etc/gitconfig, so git reads no system or user file here.
(cd "$REPO" && GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null GIT_TEST_ASSUME_DIFFERENT_OWNER=1 bash "$RR" >/dev/null 2>"$WS/err"); r=$?
[ "$r" = 5 ] && [ "$(cat "$WS/err")" = "register-run: not inside a git work tree" ] && ok "dubious ownership exits 5 without advising git init" || bad "dubious ownership" "rc=$r err=<$(cat "$WS/err")>"

# 9) a fresh registration on the default branch registers nothing until the user chose a branch: with neither --branch nor --stay it
# exits 5 with the question, a free branch name proposed in it, and only --branch <name> makes and moves to a branch.
DREPO="$WS/on-main"; DTR="$DREPO/.cc-artifacts/task-runner/active-run.json"; X=2026-01-02-export
dg() { git -C "$DREPO" "$@"; }
dcard() { printf '| Card | Title | Status |\n|---|---|---|\n| 01 | x | %s |\n' "$1" > "$DIDX"; }
dnew() { rm -rf "$DREPO"; mkdir -p "$DREPO/.cc-artifacts/tasks/$X"; git init -q -b "${1:-main}" "$DREPO"; dg config user.email t@t.t; dg config user.name t; dg remote add origin "$WS/none.git"
  printf '.cc-artifacts/\n' > "$DREPO/.gitignore"; echo a > "$DREPO/a.txt"; dg add -A; dg commit -qm init; DIDX="$DREPO/.cc-artifacts/tasks/$X/00-INDEX.md"; dcard pending; }
dreg() { (cd "$DREPO" && PATH="${DPATH:-$PATH}" bash "$RR" "$@" >"$WS/out" 2>"$WS/err"); r=$?; on=$(dg symbolic-ref -q --short HEAD 2>/dev/null); }
dsay() { printf 'rc=%s on=%s sentinel=%s err=<%s>' "$r" "$on" "$(jq -r .branch "$DTR" 2>/dev/null)" "$(cat "$WS/err")"; }
dcommit() { echo "$1" >> "$DREPO/$1.txt"; dg add -A; dg commit -qm "$1"; }
# on_main <want rc|branch> <name> <register args…>: register from main, compare the exit and the branch HEAD is on
on_main() { local want="$1" what="$2"; shift 2; dg checkout -q main; dreg "$@"; [ "$r|$on" = "$want" ] && ok "$what" || bad "$what" "want $want: $(dsay)"; }
# asks <proposed name> <name> <register args…>: from main, exit 5 on main with the branch question, proposing that name
ASKED='is the default branch and neither --branch nor --stay was given, so nothing is registered.'
asks() { local want="$1" what="$2"; shift 2; dg checkout -q main; dreg "$@"; [ "$r|$on" = "5|main" ] && grep -qF "main $ASKED" "$WS/err" && grep -qF "with --branch <name> (a new branch, for example $want;" "$WS/err" && ok "$what" || bad "$what" "want the question, proposing $want: $(dsay)"; }

dnew; echo edited >> "$DREPO/a.txt"; h=$(dg rev-parse HEAD); asks "$X" "on main: asks for the branch, proposing the card set's name" --index "$DIDX" --session d1
[ ! -e "$DTR" ] && [ "$(dg branch --list | wc -l | tr -d ' ')" = 1 ] && ok "on main: until that answer, no run is registered and no branch is made" || bad "on main: nothing registered" "$(dsay)"
dreg --index "$DIDX" --session d1 --branch "$X"
[ "$r|$on|$(jq -r '.branch + "|" + .start_sha + "|" + .base' "$DTR")" = "0|$X|$X|$h|$h" ] \
  && ok "on main with --branch: registers on that new branch" || bad "on main: new branch" "$(dsay)"
grep -q "this run works on the new branch $X, made from main" "$WS/err" && ok "on main: says which branch the run works on" || bad "on main: says so" "$(dsay)"
[ "$(tail -n 1 "$DREPO/a.txt")" = edited ] && ok "on main: the uncommitted edit comes along" || bad "on main: uncommitted edit" "$(cat "$DREPO/a.txt")"
dcommit card1; dcard 'done (a1b2c3d)'; dreg --index "$DIDX" --session d1
[ "$r|$on|$(dg branch --list | wc -l | tr -d ' ')" = "0|$X|2" ] && grep -q '^resumed' "$WS/out" \
  && ok "a second call resumes on that branch and makes no other" || bad "second call on the run branch" "$(dsay)"

before=$(cat "$DTR"); printf x > "$DREPO/.cc-artifacts/task-runner/rv/return-01@a.md"
on_main '5|main' "back on main with a card done: exit 5" --index "$DIDX" --session d1
[ "$(cat "$DTR")" = "$before" ] && [ -e "$DREPO/.cc-artifacts/task-runner/rv/return-01@a.md" ] && grep -q "last registered on $X" "$WS/err" \
  && ok "that refusal names the branch the run was on, and keeps its records" || bad "refusal names the branch" "$(dsay)"
asks "$X-2" "--from-here still asks for the branch, proposing the next free name" --index "$DIDX" --from-here
on_main '5|main' "--branch with a taken name is refused" --index "$DIDX" --from-here --branch "$X"
grep -qF "$X is taken here" "$WS/err" && ok "and says the name is taken" || bad "says the name is taken" "$(dsay)"
on_main "0|$X-2" "--from-here with --branch starts that branch" --index "$DIDX" --from-here --branch "$X-2"
on_main '0|main' "--stay goes on on main" --index "$DIDX" --stay
on_main '0|main' "a run registered on main resumes there" --index "$DIDX"
mv "$DTR" "$DREPO/.cc-artifacts/task-runner/closed-run.json"
asks "$X-3" "done cards of a run that closed on main are on main, so only the branch is asked" --index "$DIDX"
dcard pending; asks "$X-3" "no card started: a taken name only moves the proposal to the next one" --index "$DIDX" --fresh

dnew; dg checkout -q -b feat/export; dreg --index "$DIDX"; dcommit card1; dcard 'done (a1b2c3d)'
on_main '5|main' "a run on a branch of another name is not started over" --index "$DIDX"
grep -q 'last registered on feat/export' "$WS/err" && ok "and that branch is named" || bad "names feat/export" "$(dsay)"

dnew; dg branch run; asks run-2 "an inline list is offered the next free name"
dg branch deep/er; dg branch Fix-nav-tabs-lock/x; dg tag v3; dg update-ref refs/remotes/origin/far HEAD; dg update-ref refs/remotes/origin/nest/x HEAD
asks deep-2 "a name other branches live under is taken" --slug deep
asks nest-2 "so is one they live under on a remote" --slug nest
asks far-2 "a remote's branch name is taken" --slug far
asks v3-2 "a tag's name is taken" --slug v3
asks Fix-nav "a slug git would refuse is cleaned" --slug '..Fix: nav?'
asks main-2 "a slug named like the default branch still proposes another" --slug main
asks run-2 "a slug git reserves falls back to run" --slug HEAD
printf '#!/bin/sh\nexit 1\n' > "$DREPO/.git/hooks/post-checkout"; chmod +x "$DREPO/.git/hooks/post-checkout"
on_main '0|hooked' "a failing post-checkout hook does not read as a failed move" --slug hooked --branch hooked; rm "$DREPO/.git/hooks/post-checkout"

dnew; on_main '0|main' "--stay on an inline list" --slug nav --stay
on_main '0|main' "--stay holds for a repeat call of that list" --slug nav
asks nav "--fresh forgets it" --slug nav --fresh
on_main '0|main' "--stay on an unnamed list" --stay
asks run "another unnamed list does not inherit it"
NOJQ="$WS/nojq"; mkdir -p "$NOJQ"; for t in bash sh git sed grep awk tr cat mkdir mktemp mv rm chmod basename dirname touch; do p=$(command -v "$t") && ln -sf "$p" "$NOJQ/$t"; done
dnew; on_main '0|main' "--stay on a card set" --index "$DIDX" --stay
DPATH="$NOJQ"; on_main '0|main' "--stay holds without jq" --index "$DIDX"; DPATH=""

dnew; dg checkout -q -b side; dcommit side; dg checkout -q main; dcommit other; dg merge -q --no-ff --no-commit side >/dev/null 2>&1; dreg --index "$DIDX" --branch "$X"
[ "$r|$on" = "5|main" ] && [ -e "$DREPO/.git/MERGE_HEAD" ] && [ ! -e "$DTR" ] && grep -q 'could not move this run from main' "$WS/err" \
  && ok "a merge waiting for its commit is refused and kept, and nothing is registered" || bad "merge waiting for its commit" "$(dsay)"

dnew; dg remote remove origin; asks "$X" "no remote: the branch is asked all the same" --index "$DIDX"
grep -qF 'there is no remote here, so no pull request can be opened from it' "$WS/err" && ok "and the question says no pull request can be opened from it" || bad "no remote: no PR route" "$(dsay)"
dnew develop; dg branch main; dg update-ref refs/remotes/origin/develop HEAD; dg symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/develop
on_main '0|main' "origin/HEAD names develop: main is not the default branch" --slug one
dg checkout -q develop; dreg --slug two
[ "$r|$on" = "5|develop" ] && grep -qF "develop $ASKED" "$WS/err" && ok "origin/HEAD names develop: a run started there is asked for its branch" || bad "develop default" "$(dsay)"
dnew; dg update-ref refs/remotes/origin/main HEAD; dg symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/master
asks three "origin/HEAD left naming a renamed branch does not hide main" --slug three
dreg --slug three --branch three; dcommit later; dreg --slug three --fresh
[ "$(jq -r .base "$DTR")" = "$(dg rev-parse main)" ] && ok "and the run's base is still its merge-base with main" || bad "base beside a renamed default" "$(cat "$DTR")"
dg branch -m main master; dg checkout -q --detach master; dcommit upstream; dg update-ref refs/remotes/origin/main HEAD; dg checkout -q -b cut; dcommit work; dreg --slug cut
[ "$(jq -r .base "$DTR")" = "$(dg rev-parse refs/remotes/origin/main)" ] && ok "a local branch still under the old name is not the base" || bad "base beside an old local master" "$(cat "$DTR")"
dnew trunk; dreg --slug four
[ "$r|$on" = "0|trunk" ] && ok "no origin/HEAD, main or master: the branch is left alone" || bad "trunk" "$(dsay)"

# start-prints: cards written for the old plugins draw one line per old command on stderr; the run is registered and the files stay as they were
OLDSET="$WS/oldset"; mkdir -p "$OLDSET"; git init -q -b work "$OLDSET"; git -C "$OLDSET" config user.email t@t.t; git -C "$OLDSET" config user.name t
printf '| 01 | x | pending |\n' > "$OLDSET/00-INDEX.md"; printf 'Run it with /task-runner:run.\n' > "$OLDSET/01-x.md"; git -C "$OLDSET" add -A; git -C "$OLDSET" commit -qm i
sum=$(cat "$OLDSET"/*.md | cksum); (cd "$OLDSET" && bash "$RR" --index 00-INDEX.md >"$WS/out" 2>"$WS/err"); r=$?
[ "$r" = 0 ] && grep -q '^registered ' "$WS/out" && [ "$(grep -c 'old plugins' "$WS/err")" = 1 ] && [ "$sum" = "$(cat "$OLDSET"/*.md | cksum)" ] \
  && grep -qF 'these cards were written for the old plugins: /task-runner:run is now /ccm-work:run' "$WS/err" \
  && ok "start-prints: an old command in a card is named with its new one" || bad "start-prints" "rc=$r out=<$(cat "$WS/out")> err=<$(cat "$WS/err")>"
printf 'Run it with /ccm-work:run.\n' > "$OLDSET/01-x.md"; (cd "$OLDSET" && bash "$RR" --index 00-INDEX.md >/dev/null 2>"$WS/err")
grep -q 'old plugins' "$WS/err" && bad "control: new names draw no line" "$(cat "$WS/err")" || ok "control: new names draw no line"

exit $rc
