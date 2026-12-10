#!/usr/bin/env bash
# Fixture tests for hooks/drift.sh — the ad-hoc complement to scope.sh.
#
# THE POSITIVE CASE IS NOT OPTIONAL, and this harness exists because of that. An earlier
# draft piped transcript lines through jq's `fromjson` — which wants a JSON-encoded
# STRING, while transcript lines are JSON OBJECTS — so every line was discarded and the
# hook was silent on every input. All three silence fixtures passed. Only the fixture that
# demands it FIRE caught it. A suite of silence assertions cannot tell correct suppression
# from a dead hook.
set -u
unset CLAUDE_PROJECT_DIR   # the hook's state-root resolver reads it; fixtures must not inherit it
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
HOOK="$ROOT/hooks/drift.sh"
[ -f "$HOOK" ] || { echo "FAIL: hook not found at $HOOK"; exit 2; }
command -v jq >/dev/null 2>&1 || { echo "SKIP: jq unavailable"; exit 0; }

TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
rc=0
pass() { printf 'PASS  %s\n' "$1"; }
fail() { printf 'FAIL  %s\n      %s\n' "$1" "$2"; rc=1; }

# $1 ask, $2 file count -> transcript path
# A COUNTER, not mktemp: `mktemp "$TMP/t.XXXXXX.jsonl"` needs its X's at the END of the
# template, so on macOS the first call created a file named literally t.XXXXXX.jsonl and
# every later call failed with "File exists", returning an empty path. Every silence
# assertion then passed because the hook exited early on a missing transcript — green
# because the fixture was broken. Exactly the vacuous-assertion failure this suite exists
# to catch elsewhere.
# next_n: the counter lives in a file, since mk runs in a $(…) subshell whose increments the caller never sees.
next_n() { _n=$(( $(cat "$TMP/.n" 2>/dev/null || echo 0) + 1 )); echo "$_n" > "$TMP/.n"; }
newdir() { next_n; mkdir -p "$TMP/cwd$_n"; printf '%s' "$TMP/cwd$_n"; }
mk() {
  next_n
  local tp="$TMP/t$_n.jsonl"
  printf '{"type":"user","message":{"role":"user","content":%s}}\n' "$(jq -Rn --arg a "$1" '$a')" > "$tp"
  local i; for i in $(seq 1 "$2"); do
    printf '{"type":"assistant","message":{"role":"assistant","content":[{"type":"tool_use","name":"Edit","input":{"file_path":"/p/mod%s.ts"}}]}}\n' "$i" >> "$tp"
  done
  printf '%s' "$tp"
}
fire() { # $1 transcript, $2 cwd
  python3 -c 'import json,sys
print(json.dumps({"hook_event_name":"PostToolUse","tool_name":"Edit","cwd":sys.argv[2],
 "session_id":"11111111-2222-3333-4444-555555555555","transcript_path":sys.argv[1],
 "tool_input":{"file_path":"/p/x.ts"}}))' "$1" "$2" \
    | bash "$HOOK" 2>/dev/null | jq -r '.hookSpecificOutput.additionalContext // ""' 2>/dev/null
}

# ---- 1. FIRES: many files, none named, narrow ask ---------------------------------------
c=$(newdir)
out="$(fire "$(mk 'fix the login page title' 20)" "$c")"
case "$out" in *"20 files edited"*"20 of them not named"*) pass "fires on wide drift from a narrow ask" ;;
  *) fail "fires on wide drift from a narrow ask" "got: ${out:-<silent>}" ;; esac
case "$out" in *"Breadth is not wrongness"*) pass "asks a question rather than rendering a verdict" ;;
  *) fail "asks a question rather than rendering a verdict" "got: ${out:-<silent>}" ;; esac

# ---- 2. SILENT below the measured floor -------------------------------------------------
# p90 of 169 real edit-turns is 12. 8 is ordinary work, not drift.
c=$(newdir)
out="$(fire "$(mk 'fix the login page title' 8)" "$c")"
[ -z "$out" ] && pass "silent below the measured p90 floor" || fail "silent below the measured p90 floor" "$out"

# ---- 3. SILENT when the request ASKED for breadth ---------------------------------------
for ask in 'rename User to Account everywhere' 'migrate the whole codebase to strict mode' 'update all the files'; do
  c=$(newdir)
  out="$(fire "$(mk "$ask" 20)" "$c")"
  [ -z "$out" ] && pass "silent when the ask requests breadth: ${ask:0:28}" \
    || fail "silent when the ask requests breadth: ${ask:0:28}" "$out"
done

# ---- 4. SILENT when the files were named in the ask -------------------------------------
named="update"; for i in $(seq 1 20); do named="$named mod$i.ts"; done
c=$(newdir)
out="$(fire "$(mk "$named" 20)" "$c")"
[ -z "$out" ] && pass "silent when the ask names the files" || fail "silent when the ask names the files" "$out"

# ---- 5. SILENT while a run is registered — scope.sh owns that turn ---------------------
c=$(newdir); mkdir -p "$c/.cc-artifacts/task-runner"
echo '{"slug":"t"}' > "$c/.cc-artifacts/task-runner/active-run.json"
echo '{"allow":["src/"],"task":"01"}' > "$c/.cc-artifacts/task-runner/scope.json"
out="$(fire "$(mk 'fix the login page title' 20)" "$c")"
[ -z "$out" ] && pass "silent while a run is registered (no two voices on one lane)" \
  || fail "silent while a run is registered (no two voices on one lane)" "$out"
# A run registered before 2026-11-14 under .claude/task-runner/ is still a run.
c="$(newdir)-old"; mkdir -p "$c/.claude/task-runner"
echo '{"slug":"t"}' > "$c/.claude/task-runner/active-run.json"
echo '{"allow":["src/"],"task":"01"}' > "$c/.claude/task-runner/scope.json"
out="$(fire "$(mk 'fix the login page title' 20)" "$c")"
[ -z "$out" ] && pass "silent while a run registered under .claude/task-runner/ is open" \
  || fail "silent while a run registered under .claude/task-runner/ is open" "$out"
# A LEFTOVER scope.json with no run: scope.sh ignores it since 0.41.0, so yielding to it
# would leave nobody watching.
c="$(newdir)-left"; mkdir -p "$c/.cc-artifacts/task-runner"
echo '{"allow":[]}' > "$c/.cc-artifacts/task-runner/scope.json"
out="$(fire "$(mk 'fix the login page title' 20)" "$c")"
[ -n "$out" ] && pass "a leftover scope.json with no run does not mute it" \
  || fail "a leftover scope.json with no run does not mute it" "stayed silent"

# ---- 6. bounded per REQUEST, and a new request may speak again --------------------------
c="$TMP/cwd-bound"; mkdir -p "$c"; tp="$(mk 'fix the login page title' 20)"
a="$(fire "$tp" "$c")"; b="$(fire "$tp" "$c")"
if [ -n "$a" ] && [ -z "$b" ]; then pass "one question per request, not per edit"
else fail "one question per request, not per edit" "first='${a:0:30}' second='${b:0:30}'"; fi
if [ -n "$(find "$c/.cc-artifacts/task-runner" -name 'drift-*' -type f 2>/dev/null)" ]
then pass "the marker lands on disk (key hashed, not a raw path)"
else fail "the marker lands on disk (key hashed, not a raw path)" "none under $c"; fi
printf '{"type":"user","message":{"role":"user","content":"now fix the footer"}}\n' >> "$tp"
for i in $(seq 21 40); do
  printf '{"type":"assistant","message":{"role":"assistant","content":[{"type":"tool_use","name":"Edit","input":{"file_path":"/p/mod%s.ts"}}]}}\n' "$i" >> "$tp"
done
[ -n "$(fire "$tp" "$c")" ] && pass "a NEW request in the same session may speak again" \
  || fail "a NEW request in the same session may speak again" "stayed silent"

# ---- 7. FAIL-OPEN and off switches -------------------------------------------------------
printf '' | bash "$HOOK" >/dev/null 2>&1 && pass "empty stdin exits 0" || fail "empty stdin exits 0" "non-zero"
printf 'not json' | bash "$HOOK" >/dev/null 2>&1 && pass "malformed stdin exits 0" || fail "malformed stdin exits 0" "non-zero"
c=$(newdir)
out="$(CC_DRIFT=off bash -c 'python3 -c "import json,sys
print(json.dumps({\"hook_event_name\":\"PostToolUse\",\"tool_name\":\"Edit\",\"cwd\":sys.argv[2],\"transcript_path\":sys.argv[1],\"tool_input\":{\"file_path\":\"/p/x.ts\"}}))" "$1" "$2" | bash "$0"' "$HOOK" "$(mk 'fix the login page title' 20)" "$c")"
[ -z "$out" ] && pass "CC_DRIFT=off silences it" || fail "CC_DRIFT=off silences it" "$out"
# No transcript at all: nothing to compare the work against, so say nothing.
out="$(python3 -c 'import json;print(json.dumps({"hook_event_name":"PostToolUse","tool_name":"Edit","cwd":"/tmp","session_id":"s","tool_input":{"file_path":"/p/x.ts"}}))' | bash "$HOOK" 2>/dev/null)"
[ -z "$out" ] && pass "no transcript: silent rather than guessing" || fail "no transcript: silent rather than guessing" "$out"

# ---- 8. STATE ROOT (0.41.0): payload cwd in a SUBDIRECTORY of a git repo -----------------
G="$TMP/gitrepo"; mkdir -p "$G/app/Models"; git init -q "$G" 2>/dev/null
out="$(fire "$(mk 'fix the login page title' 20)" "$G/app/Models")"
[ -n "$out" ] && pass "subdirectory cwd: still fires" || fail "subdirectory cwd: still fires" "stayed silent"
[ -n "$(find "$G/.cc-artifacts/task-runner" -name 'drift-*' -type f 2>/dev/null)" ] \
  && pass "subdirectory cwd: the marker lands at the repo root" \
  || fail "subdirectory cwd: the marker lands at the repo root" "none under $G/.cc-artifacts"
[ ! -e "$G/app/Models/.claude" ] && [ ! -e "$G/app/.claude" ] && [ ! -e "$G/app/Models/.cc-artifacts" ] && [ ! -e "$G/app/.cc-artifacts" ] \
  && pass "subdirectory cwd: no .claude/ or .cc-artifacts/ created there" \
  || fail "subdirectory cwd: no .claude/ or .cc-artifacts/ created there" "found one under $G/app"
# The run registered at the root must be seen from the subdirectory too. Before, the
# yield looked under the payload cwd and spoke over scope.sh during a live run.
echo '{"slug":"t"}' > "$G/.cc-artifacts/task-runner/active-run.json"
echo '{"allow":["src/"],"task":"01"}' > "$G/.cc-artifacts/task-runner/scope.json"
out="$(fire "$(mk 'fix the header nav' 20)" "$G/app/Models")"
[ -z "$out" ] && pass "subdirectory cwd: yields to the run registered at the root" \
  || fail "subdirectory cwd: yields to the run registered at the root" "$out"

# ---- 9. NEW FILES under a directory this request created are the feature, not drift ------
# "build a homepage" wrote 12 new files under a new components/welcome/ and was told 12 of 12
# were unnamed (2026-10-13 retro). The transcript marks each Write that created its file.
mkc() { # $1 ask, $2 dir, $3 count -> transcript path; each file is created on disk too
  next_n; local tp="$TMP/t$_n.jsonl" i f
  printf '{"type":"user","message":{"role":"user","content":%s}}\n' "$(jq -Rn --arg a "$1" '$a')" > "$tp"
  mkdir -p "$2"
  for i in $(seq 1 "$3"); do
    f="$2/part$i.tsx"; : > "$f"
    jq -cn --arg f "$f" '{type:"assistant",message:{role:"assistant",content:[{type:"tool_use",name:"Write",input:{file_path:$f}}]}}' >> "$tp"
    jq -cn --arg f "$f" '{type:"user",message:{role:"user",content:[{type:"tool_result",content:"File created successfully"}]},toolUseResult:{type:"create",filePath:$f}}' >> "$tp"
  done
  printf '%s' "$tp"
}
N="$TMP/newdir"; mkdir -p "$N"; git init -q "$N" 2>/dev/null
out="$(fire "$(mkc 'build the homepage' "$N/components/welcome" 14)" "$N")"
[ -z "$out" ] && pass "silent on new files under a directory the request created" \
  || fail "silent on new files under a directory the request created" "$out"
# The same new files beside one that was already there: the directory is not new, so they count.
E="$TMP/olddir"; mkdir -p "$E/components/shared"; git init -q "$E" 2>/dev/null; : > "$E/components/shared/Button.tsx"
out="$(fire "$(mkc 'fix the login page title' "$E/components/shared" 14)" "$E")"
case "$out" in *"14 files edited"*) pass "new files in a directory that already held one still count" ;;
  *) fail "new files in a directory that already held one still count" "got: ${out:-<silent>}" ;; esac

# ---- 10. THE ASK IS THE LAST HUMAN PROMPT (0.68.12) ------------------------------------
# candor gate.sh's `human`: a line the host writes as "user" is no request. Each of these follows 20 edits; read as the
# request, it would leave "0 files since the request" and the hook silent.
i=0
while IFS= read -r line; do
  i=$((i + 1)); tp="$(mk 'fix the login page title' 20)"; printf '%s\n' "$line" >> "$tp"
  c="$TMP/cwd-human$i"; mkdir -p "$c"
  out="$(fire "$tp" "$c")"
  case "$out" in *"20 files edited"*) pass "not a request: ${line:0:72}" ;;
    *) fail "not a request: ${line:0:72}" "got: ${out:-<silent>}" ;; esac
done <<'EOF'
{"type":"user","message":{"role":"user","content":"Stop hook feedback:\n[candor] name the files mod1.ts mod2.ts"}}
{"type":"user","isCompactSummary":true,"message":{"role":"user","content":"This session is being continued from a previous conversation."}}
{"type":"user","message":{"role":"user","content":"<command-message>review</command-message>\n<command-name>/review</command-name>"}}
{"type":"user","isMeta":true,"message":{"role":"user","content":"Base directory for this skill: /x"}}
{"type":"user","message":{"role":"user","content":"[SYSTEM NOTIFICATION - NOT USER INPUT] a background task finished"}}
{"type":"user","message":{"role":"user","content":"Caveat: The messages below were generated by the user while running local commands."}}
{"type":"user","message":{"role":"user","content":"Another Claude session sent a message: done"}}
{"type":"user","message":{"role":"user","content":[{"type":"text","text":"<system-reminder>x</system-reminder>"}]}}
EOF
# A prompt whose content is a list of text blocks (text pasted beside an image) is a request too.
next_n; tp="$TMP/t$_n.jsonl"
printf '{"type":"user","message":{"role":"user","content":[{"type":"text","text":"fix the login page title"}]}}\n' > "$tp"
for i in $(seq 1 20); do
  printf '{"type":"assistant","message":{"role":"assistant","content":[{"type":"tool_use","name":"Edit","input":{"file_path":"/p/mod%s.ts"}}]}}\n' "$i" >> "$tp"
done
c="$TMP/cwd-blocks"; mkdir -p "$c"
out="$(fire "$tp" "$c")"
case "$out" in *"20 files edited"*) pass "a prompt of text blocks is the request" ;; *) fail "a prompt of text blocks is the request" "got: ${out:-<silent>}" ;; esac

# ---- 11. A LONG TURN: read back to the prompt, bounded by 8 MiB (0.68.12) ---------------
# filler <file> <lines>: tool results, the bulk of a real long turn, ~130 bytes each.
filler() { awk -v n="$2" 'BEGIN { for (i = 1; i <= n; i++) printf "{\"type\":\"user\",\"message\":{\"role\":\"user\",\"content\":[{\"type\":\"tool_result\",\"content\":\"line %08d of output\"}]}}\n", i }' >> "$1"; }
# A 25k-line turn: the request, its 20 edits, then 25,000 lines of tool output, far more than any fixed line window holds.
tp="$(mk 'fix the login page title' 20)"; filler "$tp" 25000
c="$TMP/cwd-long"; mkdir -p "$c"
out="$(fire "$tp" "$c")"
case "$out" in *"20 files edited"*) pass "a 25k-line turn: the request is found and the 20 edits counted" ;;
  *) fail "a 25k-line turn: the request is found and the 20 edits counted" "got: ${out:-<silent>} ($(wc -c < "$tp") bytes)" ;; esac
# Past the bound: the request, 9 MiB of output, then 20 edits. Drift says it cannot find the request, once.
next_n; tp="$TMP/t$_n.jsonl"
printf '{"type":"user","message":{"role":"user","content":"fix the login page title"}}\n' > "$tp"
filler "$tp" 75000
for i in $(seq 1 20); do
  printf '{"type":"assistant","message":{"role":"assistant","content":[{"type":"tool_use","name":"Edit","input":{"file_path":"/p/mod%s.ts"}}]}}\n' "$i" >> "$tp"
done
c="$TMP/cwd-far"; mkdir -p "$c"
a="$(fire "$tp" "$c")"; b="$(fire "$tp" "$c")"
case "$a" in *"20 files were edited in the last 8 MiB"*"does not guess"*) pass "past 8 MiB: says it could not find the request" ;;
  *) fail "past 8 MiB: says it could not find the request" "got: ${a:-<silent>} ($(wc -c < "$tp") bytes)" ;; esac
[ -z "$b" ] && pass "past 8 MiB: said once, not on every edit" || fail "past 8 MiB: said once, not on every edit" "$b"
far=$(find "$c/.cc-artifacts/task-runner" -name 'drift-far-*' 2>/dev/null | head -n 1)
[ "$(sed -n 1p "$far" 2>/dev/null)" = "$(wc -c < "$tp" | tr -d ' ') 1" ] && [ "$(sed -n '2,$p' "$far" 2>/dev/null | grep -c '^/p/mod')" = 20 ] \
  && pass "past 8 MiB: the marker keeps the size searched, that it spoke and the files seen" \
  || fail "past 8 MiB: the marker keeps the size searched, that it spoke and the files seen" "$(cat "$far" 2>&1)"
# Later calls read only what was written after that size. A prompt planted 1 MiB before it, same byte count, is never read
# again: rescanning the 8 MiB would find it and count the 20 edits after it.
L=$(( $(wc -l < "$tp") - 20 - 9500 ))
awk -v k="$L" 'NR == k { s = "{\"type\":\"user\",\"message\":{\"role\":\"user\",\"content\":\"fix the header nav\"}"; while (length(s) < length($0) - 1) s = s " "; print s "}"; next } { print }' "$tp" > "$tp.new" && mv "$tp.new" "$tp"
out="$(fire "$tp" "$c")"
[ -z "$out" ] && pass "past 8 MiB: a later call reads only the bytes written since, not the 8 MiB again" || fail "past 8 MiB: a later call rescanned the window" "$out"
printf '{"type":"user","message":{"role":"user","content":"now fix the footer"}}\n' >> "$tp"
for i in $(seq 21 40); do
  printf '{"type":"assistant","message":{"role":"assistant","content":[{"type":"tool_use","name":"Edit","input":{"file_path":"/p/mod%s.ts"}}]}}\n' "$i" >> "$tp"
done
out="$(fire "$tp" "$c")"
case "$out" in *"20 files edited since the request"*) pass "past 8 MiB: a new request is found and counted again" ;;
  *) fail "past 8 MiB: a new request is found and counted again" "got: ${out:-<silent>}" ;; esac
[ -z "$(find "$c/.cc-artifacts/task-runner" -name 'drift-far-*' 2>/dev/null)" ] && pass "past 8 MiB: the found request clears the could-not-find marker" \
  || fail "past 8 MiB: the found request clears the could-not-find marker" "still there"
# Under the floor past the bound: nothing to say.
next_n; tp="$TMP/t$_n.jsonl"
printf '{"type":"user","message":{"role":"user","content":"fix the login page title"}}\n' > "$tp"; filler "$tp" 75000
c="$TMP/cwd-far-quiet"; mkdir -p "$c"
[ -z "$(fire "$tp" "$c")" ] && pass "past 8 MiB with no edits in the window: silent" || fail "past 8 MiB with no edits in the window: silent" "spoke"
# Distinct files, not edits: the marker's count across calls is of paths, so one file edited on every call stays one file.
far_edit() { printf '{"type":"assistant","message":{"role":"assistant","content":[{"type":"tool_use","name":"Edit","input":{"file_path":"%s"}}]}}\n' "$1" >> "$tp"; fire "$tp" "$c"; }
out=""; for i in $(seq 1 14); do out="$out$(far_edit /p/same.ts)"; done
[ -z "$out" ] && pass "past 8 MiB: one file edited on 14 calls is one file: silent" || fail "past 8 MiB: one file edited on 14 calls is one file" "$out"
out=""; for i in $(seq 1 10); do out="$out$(far_edit "/p/other$i.ts")"; done
[ -z "$out" ] && pass "past 8 MiB: eleven distinct files over many calls: silent" || fail "past 8 MiB: eleven distinct files over many calls: silent" "$out"
out="$(far_edit /p/other11.ts)"
case "$out" in *"12 files were edited"*) pass "past 8 MiB: the twelfth distinct file speaks" ;; *) fail "past 8 MiB: the twelfth distinct file speaks" "got: ${out:-<silent>}" ;; esac

# ---- 12. A RUN MUTES ONLY WHILE LIVE: 24 h, this session or none, where scope.sh checks (0.68.12)
stamp_old() { touch -t "$(date -d '25 hours ago' +%Y%m%d%H%M 2>/dev/null || date -v-25H +%Y%m%d%H%M)" "$1"; }
c="$TMP/cwd-stale"; mkdir -p "$c/.cc-artifacts/task-runner"
echo '{"slug":"t"}' > "$c/.cc-artifacts/task-runner/active-run.json"; echo '{"allow":["src/"],"task":"01"}' > "$c/.cc-artifacts/task-runner/scope.json"
stamp_old "$c/.cc-artifacts/task-runner/active-run.json"; stamp_old "$c/.cc-artifacts/task-runner/scope.json"
out="$(fire "$(mk 'fix the login page title' 20)" "$c")"
[ -n "$out" ] && pass "an active-run.json older than 24 h mutes nothing" || fail "an active-run.json older than 24 h mutes nothing" "stayed silent"
c="$TMP/cwd-other"; mkdir -p "$c/.cc-artifacts/task-runner"
echo '{"slug":"t","session_id":"99999999-0000-0000-0000-000000000000"}' > "$c/.cc-artifacts/task-runner/active-run.json"
echo '{"allow":["src/"],"task":"01"}' > "$c/.cc-artifacts/task-runner/scope.json"
out="$(fire "$(mk 'fix the login page title' 20)" "$c")"
[ -n "$out" ] && pass "another session's run mutes nothing" || fail "another session's run mutes nothing" "stayed silent"
c="$TMP/cwd-mine"; mkdir -p "$c/.cc-artifacts/task-runner"
echo '{"slug":"t","session_id":"11111111-2222-3333-4444-555555555555"}' > "$c/.cc-artifacts/task-runner/active-run.json"
echo '{"allow":["src/"],"task":"01"}' > "$c/.cc-artifacts/task-runner/scope.json"
out="$(fire "$(mk 'fix the login page title' 20)" "$c")"
[ -z "$out" ] && pass "this session's run, under 24 h old, mutes it" || fail "this session's run, under 24 h old, mutes it" "$out"
# scope.sh stands down on a run registered on another branch, or one whose cards are all closed: drift speaks there.
B="$TMP/branchrepo"; mkdir -p "$B/.cc-artifacts/task-runner" "$B/cards"; git init -q "$B" 2>/dev/null
git -C "$B" symbolic-ref HEAD refs/heads/feature 2>/dev/null
printf '| # | Title | Status |\n|---|---|---|\n| 01 | a | done |\n| 02 | b | pending |\n' > "$B/cards/00-INDEX.md"
echo '{"slug":"t","branch":"feature","index_path":"cards/00-INDEX.md"}' > "$B/.cc-artifacts/task-runner/active-run.json"
echo '{"allow":["src/"],"task":"01"}' > "$B/.cc-artifacts/task-runner/scope.json"
out="$(fire "$(mk 'fix the login page title' 20)" "$B")"
[ -z "$out" ] && pass "a run on this branch with an open card mutes it" || fail "a run on this branch with an open card mutes it" "$out"
echo '{"slug":"t","branch":"other","index_path":"cards/00-INDEX.md"}' > "$B/.cc-artifacts/task-runner/active-run.json"; touch "$B/.cc-artifacts/task-runner/scope.json"
out="$(fire "$(mk 'fix the login page title' 20)" "$B")"
[ -n "$out" ] && pass "a run registered on another branch mutes nothing (scope.sh is silent there)" || fail "a run registered on another branch mutes nothing" "stayed silent"
echo '{"slug":"t","branch":"feature","index_path":"cards/00-INDEX.md"}' > "$B/.cc-artifacts/task-runner/active-run.json"; touch "$B/.cc-artifacts/task-runner/scope.json"
printf '| # | Title | Status |\n|---|---|---|\n| 01 | a | done |\n| 02 | b | skipped (dropped) |\n' > "$B/cards/00-INDEX.md"
rm -rf "$B/.cc-artifacts/task-runner"/drift-*
out="$(fire "$(mk 'fix the login page title' 20)" "$B")"
[ -n "$out" ] && pass "a run whose cards are all closed mutes nothing (scope.sh is silent there)" || fail "a run whose cards are all closed mutes nothing" "stayed silent"
# A live run mutes it with no scope file too: an inline run writes none, and "/task-runner:run" names no file, so every edit of
# the run would read as unnamed.
c=$(newdir); mkdir -p "$c/.cc-artifacts/task-runner"; echo '{"slug":"t"}' > "$c/.cc-artifacts/task-runner/active-run.json"
out="$(fire "$(mk 'fix the login page title' 20)" "$c")"
[ -z "$out" ] && pass "a live run with no scope file (an inline run) mutes it" || fail "a live run with no scope file (an inline run) mutes it" "$out"
echo '{"allow":["src/"],"task":"01"}' > "$c/.cc-artifacts/task-runner/scope.json"; touch -t 202501010000 "$c/.cc-artifacts/task-runner/scope.json"
rm -f "$c/.cc-artifacts/task-runner"/drift-*
out="$(fire "$(mk 'fix the login page title' 20)" "$c")"
[ -z "$out" ] && pass "a live run whose only scope file is a leftover mutes it" || fail "a live run whose only scope file is a leftover mutes it" "$out"
# The run's index is its heartbeat too: a registration two days old whose index moved an hour ago is live.
stamp() { date -d "$1 ago" +%Y%m%d%H%M 2>/dev/null || date -v-"$2" +%Y%m%d%H%M; }
c=$(newdir); mkdir -p "$c/.cc-artifacts/task-runner" "$c/cards"
printf '| # | Title | Status |\n|---|---|---|\n| 01 | a | pending |\n' > "$c/cards/00-INDEX.md"
echo '{"slug":"t","index_path":"cards/00-INDEX.md"}' > "$c/.cc-artifacts/task-runner/active-run.json"
echo '{"allow":["src/"],"task":"01"}' > "$c/.cc-artifacts/task-runner/scope.json"
touch -t "$(stamp '2 days' 48H)" "$c/.cc-artifacts/task-runner/active-run.json" "$c/.cc-artifacts/task-runner/scope.json"; touch -t "$(stamp '1 hour' 1H)" "$c/cards/00-INDEX.md"
out="$(fire "$(mk 'fix the login page title' 20)" "$c")"
[ -z "$out" ] && pass "a run registered two days ago whose index moved an hour ago mutes it" || fail "a run whose index moved an hour ago mutes it" "$out"
touch -t "$(stamp '2 days' 48H)" "$c/cards/00-INDEX.md"
out="$(fire "$(mk 'fix the login page title' 20)" "$c")"
[ -n "$out" ] && pass "a run whose registration and index are both two days old mutes nothing" || fail "a run idle two days mutes nothing" "stayed silent"

# The request rule is candor gate.sh's: its `def human` and this hook's must read alike, or one plugin learns a new injected
# prefix and the other takes that line as the request.
G2="$ROOT/../candor/hooks/gate.sh"
# jqdef <file> <name>: the text of `def <name>: … ;`, whitespace folded; the closing ; is the first outside brackets and strings.
jqdef() { python3 -c 'import sys
s = open(sys.argv[1]).read(); i = s.find("def %s:" % sys.argv[2])
if i < 0: sys.exit(1)
d = 0; q = False; e = False; j = i
while j < len(s):
    c = s[j]
    if q:
        if e: e = False
        elif c == "\\": e = True
        elif c == "\"": q = False
    elif c == "\"": q = True
    elif c in "([{": d += 1
    elif c in ")]}": d -= 1
    elif c == ";" and d == 0: break
    j += 1
print(" ".join(s[i:j + 1].split()))' "$1" "$2" 2>/dev/null; }
if [ -f "$G2" ]; then
  for name in atext utext lead human ide_skip; do
    a=$(jqdef "$HOOK" "$name"); b=$(jqdef "$G2" "$name")
    if [ -z "$b" ] && [ "$name" = ide_skip ]; then printf 'SKIP: candor gate.sh has no def ide_skip yet, so it is not compared\n'; continue; fi
    [ -n "$a" ] && [ "$a" = "$b" ] && pass "def $name matches candor gate.sh's" || fail "def $name matches candor gate.sh's" "drift: $a | candor: $b"
  done
else
  printf 'SKIP: candor gate.sh not beside this plugin, so the request defs are not compared\n'
fi

# Leading IDE-context text (an <ide_opened_file> block) is dropped before the prompt is judged, in its own block or the same one.
for content in '[{"type":"text","text":"<ide_opened_file>The user opened /p/x.ts in the IDE.</ide_opened_file>"},{"type":"text","text":"fix the login page title"}]' \
               '"<ide_selection>The user selected lines 1-3.</ide_selection>\nfix the login page title"'; do
  next_n; tp="$TMP/t$_n.jsonl"
  printf '{"type":"user","message":{"role":"user","content":%s}}\n' "$content" > "$tp"
  for i in $(seq 1 20); do
    printf '{"type":"assistant","message":{"role":"assistant","content":[{"type":"tool_use","name":"Edit","input":{"file_path":"/p/mod%s.ts"}}]}}\n' "$i" >> "$tp"
  done
  c=$(newdir); out="$(fire "$tp" "$c")"
  case "$out" in *"20 files edited"*) pass "a prompt behind IDE context is the request: ${content:0:40}" ;;
    *) fail "a prompt behind IDE context is the request: ${content:0:40}" "got: ${out:-<silent>}" ;; esac
done

# A slash command carrying arguments is a request; its arguments name the files or do not.
typed_tp() { # $1 args -> transcript: an older prompt, the command with $1, its isMeta expansion, 20 edits
  next_n; local tp="$TMP/t$_n.jsonl" i
  printf '{"type":"user","message":{"role":"user","content":"hello, look at the repo"}}\n' > "$tp"
  jq -cn --arg a "$1" '{type:"user",message:{role:"user",content:("<command-message>code-architecture:work</command-message>\n<command-name>/code-architecture:work</command-name>\n<command-args>" + $a + "</command-args>")}}' >> "$tp"
  printf '{"type":"user","isMeta":true,"message":{"role":"user","content":[{"type":"text","text":"Start any coding work here."}]}}\n' >> "$tp"
  for i in $(seq 1 20); do
    printf '{"type":"assistant","message":{"role":"assistant","content":[{"type":"tool_use","name":"Edit","input":{"file_path":"/p/mod%s.ts"}}]}}\n' "$i" >> "$tp"
  done
  printf '%s' "$tp"
}
named=""; for i in $(seq 1 20); do named="$named mod$i.ts"; done
c=$(newdir); out="$(fire "$(typed_tp "update$named")" "$c")"
[ -z "$out" ] && pass "a slash command whose arguments name the files is the request: silent" || fail "a slash command naming the files" "$out"
c=$(newdir); out="$(fire "$(typed_tp "fix the login page title")" "$c")"
case "$out" in *"20 files edited"*"20 of them not named"*) pass "a slash command whose arguments name none: fires" ;; *) fail "a slash command naming none" "got: ${out:-<silent>}" ;; esac

printf '\n'
[ "$rc" -eq 0 ] && printf 'drift.test: all cases passed\n' || printf 'drift.test: FAILURES above\n'
exit "$rc"
