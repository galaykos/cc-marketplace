#!/usr/bin/env bash
# check-receipt.test.sh — scripts/check-receipt.sh in throwaway repos: the receipt and log `run` writes, the one line and exit
#   `check` gives, and each change that must turn a receipt stale or leave it fresh.
set -u
unset CLAUDE_PROJECT_DIR GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE

here=$(cd "$(dirname "$0")" && pwd) || exit 1
CR="$here/../check-receipt.sh"
command -v git >/dev/null 2>&1 && command -v jq >/dev/null 2>&1 || { echo "SKIP: git and jq are required"; exit 0; }

rc=0
ok()  { echo "PASS: $1"; }
bad() { echo "FAIL: $1 — $2"; rc=1; }
WS=$(mktemp -d) || exit 1
trap 'rm -rf "$WS"' EXIT
n=0

# Sets R to a new repo of its own; stops the harness before any git write could reach an enclosing repo.
fresh_repo() {
  n=$((n + 1)); R="$WS/r$n"
  mkdir -p "$R/src" || exit 1
  git -C "$R" init -q || exit 1
  [ "$(git -C "$R" rev-parse --git-dir)" = .git ] || { echo "FAIL: $R is not a repo of its own; stopping before git writes reach another"; exit 1; }
  git -C "$R" config user.email t@t.t && git -C "$R" config user.name t
}
# Sets R to a new repo with one commit and a passing `suite` receipt.
seeded() {
  fresh_repo
  printf 'one\n' > "$R/src/a.txt"; printf 'two\n' > "$R/b.txt"
  git -C "$R" add -A && git -C "$R" commit -qm seed
  in_r run --name suite -- sh -c 'echo suite ok' >/dev/null 2>&1
}
in_r() { (cd "$R" || exit 1; "$CR" "$@"); }
check() { (cd "$1" || exit 1; "$CR" check --name "${2:-suite}"); }
is_fresh() { local out; out=$(check "$1" "${3:-suite}"); local r=$?
  [ "$r" = 0 ] && [ "${out#fresh: }" != "$out" ] && ok "$2" || bad "$2" "rc=$r out=<$out>"; }
is_stale() { local out; out=$(check "$1" "${4:-suite}"); local r=$?
  [ "$r" = 1 ] && case "$out" in "stale: "*"$3"*) true ;; *) false ;; esac && ok "$2" || bad "$2" "rc=$r out=<$out>"; }
edit_receipt() { jq "$1" "$R/.cc-artifacts/task-runner/receipt.json" > "$WS/edited" && mv "$WS/edited" "$R/.cc-artifacts/task-runner/receipt.json"; }

seeded; H=$(git -C "$R" rev-parse HEAD)
out=$(check "$R"); r=$?
[ "$r" = 0 ] && [ "$out" = "fresh: suite passed at ${H:0:7} (sh -c 'echo suite ok')" ] \
  && ok "a passing run reads fresh: one line naming the check, HEAD's first 7 and the command" || bad "fresh line" "rc=$r out=<$out>"
jq -e --arg h "$H" --arg log ".cc-artifacts/task-runner/receipts/suite-${H:0:12}.txt" \
  '.version == 1 and .head == $h and (.tree | test("^[0-9a-f]{40,64}$")) and (.checks | keys) == ["suite"]
   and .checks.suite.cmd == "sh -c '"'"'echo suite ok'"'"'" and .checks.suite.exit == 0 and .checks.suite.log == $log
   and (.checks.suite.at | test("^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9:]{8}Z$"))' "$R/.cc-artifacts/task-runner/receipt.json" >/dev/null \
  && ok "receipt.json holds version 1, the full HEAD, a tree digest and checks.suite {cmd, exit, log, at}" \
  || bad "receipt shape" "$(cat "$R/.cc-artifacts/task-runner/receipt.json")"

seeded; H=$(git -C "$R" rev-parse HEAD)
out=$(cd "$R/src" || exit 1; "$CR" run --name lint -- sh -c 'pwd; seq 1 100; exit 7' 2>/dev/null); r=$?
L="$R/.cc-artifacts/task-runner/receipts/lint-${H:0:12}.txt"
[ "$r" = 7 ] && ok "run exits with the command's exit status" || bad "run exit" "rc=$r"
[ "$(head -1 <<<"$out")" = "$R" ] && ok "run runs the command from the repo root, whatever the shell's directory" || bad "run cwd" "$(head -1 <<<"$out")"
[ "$(head -1 "$L")" = "\$ sh -c 'pwd; seq 1 100; exit 7'" ] && [ "$(sed -n 2p "$L")" = 41 ] && [ "$(tail -2 "$L" | head -1)" = 100 ] \
  && [ "$(tail -1 "$L")" = "exit 7" ] && [ "$(wc -l < "$L")" -eq 62 ] \
  && ok "the log holds the command line, the last 60 output lines and the exit status" || bad "log tail" "$(head -3 "$L"; tail -2 "$L")"
is_stale "$R" "a failed command reads stale, naming its exit" "lint failed at ${H:0:7} (exit 7)" lint
is_fresh "$R" "a second check at the same HEAD and tree keeps the first one's record"

seeded
in_r run --name suite -- sh -c 'echo "a b"; exit 0' "it's" '' >/dev/null 2>&1
cmd=$(jq -r .checks.suite.cmd "$R/.cc-artifacts/task-runner/receipt.json")
eval "set -- $cmd"
[ "$cmd" = "sh -c 'echo \"a b\"; exit 0' 'it'\\''s' ''" ] && [ $# = 5 ] && [ "$3" = 'echo "a b"; exit 0' ] && [ "$4" = "it's" ] && [ -z "$5" ] \
  && ok "the recorded command keeps each argument's quoting, so it reruns as it ran" || bad "quoting" "cmd=<$cmd> argc=$#"

seeded; in_r run --name suite -- false >/dev/null 2>&1; out=$(in_r run --name suite -- true 2>&1 >/dev/null); r=$?
[ "$r" = 0 ] && case "$out" in *"keeps the failed run of a different command"*"(false)"*) true ;; *) false ;; esac \
  && ok "a different command cannot replace a failed one at the same commit and tree, and run says so" || bad "masking message" "rc=$r out=<$out>"
is_stale "$R" "so false then true still reads stale" "suite failed"
NOTE="its result will not be recorded"
out=$(in_r run --name suite -- sh -c 'echo RAN >&2' 2>&1 >/dev/null); r=$?
out2=$(in_r run --name suite -- echo RAN 2>&1); first=$(printf '%s\n' "$out2" | head -n 1)
[ "$r" = 0 ] && case "$first" in *"$NOTE: the receipt keeps the failed run of a different command at this commit (false)"*"--replaces-failed"*) true ;; *) false ;; esac \
  && printf '%s\n' "$out2" | grep -qx RAN && ok "run says before the command starts that its result will not be recorded, and still runs it" || bad "the note before the run" "rc=$r out=<$out2>"
out2=$(in_r run --name suite -- echo RAN 2>/dev/null); [ "$out2" = RAN ] && ok "and says it on stderr" || bad "the note's stream" "<$out2>"
out2=$(in_r run --name suite --replaces-failed "the wrong command" -- false x 2>&1; in_r run --name lint -- true 2>&1; in_r run --name suite -- false 2>&1)
case "$out2" in *"$NOTE"*) bad "a run that can be recorded says it will not be" "<$out2>" ;; *) ok "twin: the same command again, another check and --replaces-failed draw no such note" ;; esac
out=$(in_r run --name suite --replaces-failed "the wrong command" -- false x 2>&1); r=$?
[ "$r" = 1 ] && case "$out" in *"takes a passing run"*) true ;; *) false ;; esac && ok "--replaces-failed with a failing run replaces nothing and says so" || bad "--replaces-failed, failing" "rc=$r out=<$out>"
is_stale "$R" "and the first failure stands" "suite failed"
out=$(in_r run --name suite --replaces-failed "the wrong command" -- true 2>&1); r=$?
[ "$r" = 0 ] && ok "--replaces-failed lets a passing run of another command replace the failure" || bad "--replaces-failed" "rc=$r out=<$out>"
out=$(check "$R"); r=$?
[ "$r" = 0 ] && case "$out" in "fresh: suite passed at "*"(true); it replaced the failed run of false (exit 1): the wrong command") true ;; *) false ;; esac \
  && ok "check says what the passing run replaced, and why" || bad "replaced line" "rc=$r out=<$out>"
in_r run --name suite -- true >/dev/null 2>&1; out=$(check "$R")
case "$out" in *"it replaced the failed run of false"*) ok "the same command run again keeps saying so" ;; *) bad "replaced line kept" "out=<$out>" ;; esac
in_r run --name suite --replaces-failed "" -- true >/dev/null 2>&1; r=$?
[ "$r" = 3 ] && ok "--replaces-failed with no reason is a usage error" || bad "--replaces-failed, empty" "rc=$r"
seeded; in_r run --name suite --replaces-failed "nothing to replace" -- true >/dev/null 2>&1
is_fresh "$R" "--replaces-failed with nothing to replace records a plain run"
case "$(check "$R")" in *replaced*) bad "a plain run says it replaced one" "$(check "$R")" ;; *) ok "and says it replaced nothing" ;; esac
seeded; in_r run --name suite -- sh -c "test -e '$WS/flag'" >/dev/null 2>&1; touch "$WS/flag"
in_r run --name suite -- sh -c "test -e '$WS/flag'" >/dev/null 2>&1; rm -f "$WS/flag"
is_fresh "$R" "the same command run again replaces its own failure"

seeded; printf 'one\nedited\n' > "$R/src/a.txt"
is_stale "$R" "an edited tracked file reads stale" "files changed since suite ran"
seeded; printf 'staged\n' > "$R/b.txt"; git -C "$R" add b.txt
is_stale "$R" "a staged change reads stale" "files changed"
seeded; git -C "$R" rm -q --cached b.txt
is_stale "$R" "a file removed from the index alone reads stale" "files changed"
seeded; printf 'new\n' > "$R/src/new.txt"
is_stale "$R" "a new untracked file outside .claude/ reads stale" "files changed"
seeded; printf 'x\n' > "$R/scratch.txt"; in_r run --name suite -- true >/dev/null 2>&1; printf 'y\n' > "$R/scratch.txt"
is_stale "$R" "an untracked file whose content changed reads stale, though its name did not" "files changed"
seeded; printf 'x\n' > "$R/tool.sh"; in_r run --name suite -- true >/dev/null 2>&1; chmod +x "$R/tool.sh"
is_stale "$R" "an untracked file made executable reads stale" "files changed"
seeded; mkdir -p "$R/.claude/notes" "$R/taskmaster-docs/tasks/x"; printf 'n\n' > "$R/.claude/notes/n.md"; printf 'i\n' > "$R/taskmaster-docs/tasks/x/00-INDEX.md"
is_fresh "$R" "untracked files in .claude/ state and taskmaster-docs/ leave it fresh"
seeded; mkdir -p "$R/.cc-artifacts/taskmaster/tasks/x"; printf 'i\n' > "$R/.cc-artifacts/taskmaster/tasks/x/00-INDEX.md"
is_fresh "$R" "an untracked card index under .cc-artifacts/ leaves it fresh"
seeded; mkdir -p "$R/.claude/skills/new"; printf 'skill\n' > "$R/.claude/skills/new/SKILL.md"
is_stale "$R" "a new untracked project skill under .claude/skills/ reads stale" "files changed"
seeded; mkdir -p "$R/.claude"; printf '{}\n' > "$R/.claude/settings.json"
is_stale "$R" "a new untracked .claude/settings.json reads stale" "files changed"
seeded; printf '.env*\n*.log\n' > "$R/.gitignore"; git -C "$R" add .gitignore; git -C "$R" commit -qm ignore
printf 'A=1\n' > "$R/.env"; in_r run --name suite -- true >/dev/null 2>&1; printf 'noise\n' > "$R/build.log"
is_fresh "$R" "another gitignored file leaves it fresh (a stated limit, not a guarantee)"
printf 'A=2\n' > "$R/.env"
is_stale "$R" "a gitignored root .env whose content changed reads stale" "files changed"
seeded; printf 'one\n' > "$R/src/a.txt"; touch -d '2001-01-01' "$R/src/a.txt" 2>/dev/null || touch "$R/src/a.txt"
sum=$(cksum < "$R/.git/index")
is_fresh "$R" "a file rewritten with the same content leaves it fresh"
[ "$(cksum < "$R/.git/index")" = "$sum" ] && ok "check leaves .git/index untouched, though a file's stat info changed" || bad "index write" "the index changed"

fresh_repo; S="$R"; printf 's\n' > "$S/s.txt"; git -C "$S" add s.txt && git -C "$S" commit -qm sub
fresh_repo; printf 'top\n' > "$R/top.txt"; git -C "$R" add top.txt && git -C "$R" -c protocol.file.allow=always submodule add -q "$S" sub >/dev/null 2>&1 && git -C "$R" commit -qm with-sub
printf 'dirty\n' > "$R/sub/s.txt"; in_r run --name suite -- true >/dev/null 2>&1; printf 'dirtier\n' > "$R/sub/s.txt"
is_stale "$R" "a further edit inside an already dirty submodule reads stale" "files changed"

seeded; git -C "$R" commit -q --allow-empty -m next
is_stale "$R" "a new commit reads stale" "the receipt is for another commit"
seeded; H=$(git -C "$R" rev-parse HEAD); rm -f "$R/.cc-artifacts/task-runner/receipts/suite-${H:0:12}.txt"
is_stale "$R" "a missing log reads stale" "the suite log is missing"
seeded; H=$(git -C "$R" rev-parse HEAD); cp "$R/.cc-artifacts/task-runner/receipts/suite-${H:0:12}.txt" "$R/.cc-artifacts/task-runner/copied.txt"
edit_receipt '.checks.suite.log = ".cc-artifacts/task-runner/copied.txt"'
is_stale "$R" "a log at any other path reads stale" "not the one this script writes"
seeded; H=$(git -C "$R" rev-parse HEAD); printf 'exit 1\n' >> "$R/.cc-artifacts/task-runner/receipts/suite-${H:0:12}.txt"
is_stale "$R" "a log whose last line is not exit 0 reads stale" "does not end with exit 0"
seeded; printf '{"version":1,"head":' > "$R/.cc-artifacts/task-runner/receipt.json"
is_stale "$R" "corrupt JSON reads stale" "the receipt cannot be read"
seeded; edit_receipt '.version = 2'
is_stale "$R" "another receipt version reads stale" "cannot be read"
seeded; edit_receipt '.checks.suite.exit = "0"'
is_stale "$R" "an exit recorded as the string \"0\" reads stale" "suite failed"
seeded; edit_receipt '.head = "0123456789abcdef0123456789abcdef01234567"'
is_stale "$R" "a receipt naming another HEAD reads stale" "another commit (0123456)"
seeded
is_stale "$R" "a name the receipt does not hold reads stale" "the receipt holds no lint check" lint
seeded; rm -f "$R/.cc-artifacts/task-runner/receipt.json"
is_stale "$R" "no receipt reads stale" "no receipt has been written"

seeded
out=$(cd "$R" || exit 1; "$CR" check --name suite --cmd "sh -c 'echo suite ok'"); r=$?
[ "$r" = 0 ] && ok "--cmd naming the recorded command reads fresh" || bad "--cmd same" "rc=$r out=<$out>"
out=$(cd "$R" || exit 1; "$CR" check --name suite --cmd true); r=$?
[ "$r" = 1 ] && [ "$out" = "stale: recorded command differs: sh -c 'echo suite ok'" ] && ok "--cmd naming another command reads stale, showing the recorded one" \
  || bad "--cmd differs" "rc=$r out=<$out>"
in_r run --name suite --cmd true -- true >/dev/null 2>&1; r=$?
[ "$r" = 3 ] && ok "--cmd belongs to check: run refuses it (exit 3)" || bad "--cmd in run" "rc=$r"

seeded; in_r run --name lint -- true >/dev/null 2>&1
git -C "$R" commit -q --allow-empty -m next; in_r run --name lint -- true >/dev/null 2>&1
[ "$(jq -c '.checks | keys' "$R/.cc-artifacts/task-runner/receipt.json")" = '["lint"]' ] && [ "$(jq -r .head "$R/.cc-artifacts/task-runner/receipt.json")" = "$(git -C "$R" rev-parse HEAD)" ] \
  && ok "a run at another HEAD replaces the receipt, never merges into it" || bad "replace" "$(cat "$R/.cc-artifacts/task-runner/receipt.json")"
is_stale "$R" "so the earlier HEAD's suite is gone from it" "holds no suite check"
seeded; printf 'dirty\n' > "$R/b.txt"; in_r run --name lint -- true >/dev/null 2>&1
[ "$(jq -c '.checks | keys' "$R/.cc-artifacts/task-runner/receipt.json")" = '["lint"]' ] && ok "a run on another tree replaces the receipt too" \
  || bad "replace tree" "$(jq -c .checks "$R/.cc-artifacts/task-runner/receipt.json")"

# A receipt written before 2026-11-14 sits in .claude/task-runner/ and names its log there: copied once, read fresh, the old dir untouched.
seeded; mv "$R/.cc-artifacts/task-runner" "$R/.claude-task-runner" && rmdir "$R/.cc-artifacts" && mkdir -p "$R/.claude" \
  && mv "$R/.claude-task-runner" "$R/.claude/task-runner" \
  && jq '.checks.suite.log |= sub("^[.]cc-artifacts/"; ".claude/")' "$R/.claude/task-runner/receipt.json" > "$WS/old" \
  && mv "$WS/old" "$R/.claude/task-runner/receipt.json"
old=$(cd "$R/.claude" && find . -type f -exec cksum {} + | sort)
is_fresh "$R" "a receipt only under .claude/task-runner/, its log named there, reads fresh"
[ -f "$R/.cc-artifacts/task-runner/receipt.json" ] && ok "and is copied to .cc-artifacts/task-runner/" || bad "legacy copy" "$(ls -A "$R/.cc-artifacts/task-runner" 2>&1)"
in_r run --name lint -- true >/dev/null 2>&1
[ "$(jq -c '.checks | keys' "$R/.cc-artifacts/task-runner/receipt.json")" = '["lint","suite"]' ] && [ -f "$R/.cc-artifacts/task-runner/receipts/lint-$(git -C "$R" rev-parse --short=12 HEAD).txt" ] \
  && [ "$(cd "$R/.claude" && find . -type f -exec cksum {} + | sort)" = "$old" ] \
  && ok "a later run writes the new receipt and log, leaving .claude/task-runner/ as it was" || bad "legacy write" "$(cat "$R/.cc-artifacts/task-runner/receipt.json")"

# Runs at once share receipt.json (0.68.12): under the noclobber lock each re-reads it, so none drops another's entry. A
#   mkdir(1) that reports success and makes nothing (uutils losing its race, made permanent) changes nothing: the lock is no mkdir.
RJ() { printf '%s' "$R/.cc-artifacts/task-runner/receipt.json"; }
seeded
for i in 1 2 3 4 5 6 7 8; do in_r run --name "p$i" -- true >/dev/null 2>&1 & done; wait
[ "$(jq -c '.checks | keys' "$(RJ)")" = '["p1","p2","p3","p4","p5","p6","p7","p8","suite"]' ] \
  && ok "eight runs at once beside an existing receipt keep all nine entries" || bad "parallel runs" "$(jq -c '.checks | keys' "$(RJ)")"
[ ! -e "$R/.cc-artifacts/task-runner/.receipt.lock" ] && ok "and leave no lock behind" || bad "lock left" "$(ls -A "$R/.cc-artifacts/task-runner")"
seeded; rm -f "$(RJ)"
for i in 1 2 3 4 5 6 7 8; do in_r run --name "q$i" -- true >/dev/null 2>&1 & done; wait
[ "$(jq '.checks | length' "$(RJ)")" = 8 ] && ok "eight runs at once with no receipt yet: one writes it, seven add to it" || bad "parallel fresh" "$(jq -c '.checks | keys' "$(RJ)")"
FAKE="$WS/fake-mkdir"; mkdir -p "$FAKE"
printf '#!/bin/sh\ncase "$1" in -p) exec %s "$@" ;; esac\nexit 0\n' "$(command -v mkdir)" > "$FAKE/mkdir"; chmod +x "$FAKE/mkdir"
seeded
for i in 1 2 3 4 5 6 7 8; do (PATH="$FAKE:$PATH"; in_r run --name "m$i" -- true >/dev/null 2>&1) & done; wait
[ "$(jq '.checks | length' "$(RJ)")" = 9 ] && ok "a mkdir that wins every race without making anything: still all nine" || bad "fake mkdir" "$(jq -c '.checks | keys' "$(RJ)")"
seeded; printf '' > "$R/.cc-artifacts/task-runner/.receipt.lock"
touch -t "$(date -d '1 minute ago' +%Y%m%d%H%M 2>/dev/null || date -v-1M +%Y%m%d%H%M)" "$R/.cc-artifacts/task-runner/.receipt.lock"
in_r run --name late -- true >/dev/null 2>&1; r=$?
[ "$r" = 0 ] && [ "$(jq -c '.checks | keys' "$(RJ)")" = '["late","suite"]' ] && [ ! -e "$R/.cc-artifacts/task-runner/.receipt.lock" ] \
  && ok "a lock a killed run left (a minute old) is taken over" || bad "stale lock" "rc=$r $(jq -c '.checks | keys' "$(RJ)")"
# A stale lock is broken by a rename: when another run took the lock between this run's look and its rename, the rename
#   moves that live lock, and it is linked back. This mv stands in for that run: it swaps in a fresh lock holding A just
#   before the rename, notes after a second whether A's lock is still in place, then releases it as A would.
MVD="$WS/mv-race"; mkdir -p "$MVD"
cat > "$MVD/mv" <<EOF
#!/bin/sh
case "\$1" in
  */.receipt.lock)
    if [ ! -e "$WS/mv-race.done" ]; then
      : > "$WS/mv-race.done"; rm -f "\$1"; printf 'A\n' > "\$1"
      ( sleep 1; [ "\$(cat "\$1" 2>/dev/null)" = A ] && echo kept > "$WS/mv-race.out" || echo lost > "$WS/mv-race.out"; rm -f "\$1" ) &
    fi ;;
esac
exec $(command -v mv) "\$@"
EOF
chmod +x "$MVD/mv"
seeded; printf 'old\n' > "$R/.cc-artifacts/task-runner/.receipt.lock"
touch -t "$(date -d '1 minute ago' +%Y%m%d%H%M 2>/dev/null || date -v-1M +%Y%m%d%H%M)" "$R/.cc-artifacts/task-runner/.receipt.lock"
(PATH="$MVD:$PATH"; in_r run --name raced -- true >/dev/null 2>&1); r=$?
sleep 1.5
[ "$r" = 0 ] && [ "$(cat "$WS/mv-race.out" 2>/dev/null)" = kept ] && [ "$(jq -c '.checks | keys' "$(RJ)")" = '["raced","suite"]' ] \
  && ok "a lock taken by another run since the stale look is put back, not deleted; this run waits for it, then records" \
  || bad "stale-lock race" "rc=$r race=$(cat "$WS/mv-race.out" 2>&1) keys=$(jq -c '.checks | keys' "$(RJ)")"

# The rename happens only while this run's token is in the lock: a run that broke the lock and wrote meanwhile keeps its entry.
#   This jq stands in for that run: after the write to the temp file, it puts its own token in the lock, adds its entry to
#   receipt.json, and releases the lock a second later.
JQD="$WS/jq-thief"; mkdir -p "$JQD"
cat > "$JQD/jq" <<'EOF'
#!/bin/sh
"$JQ_REAL" "$@"; s=$?
for a do last=$a; done
case "$*" in *'.checks[$n] = $e'*)
  if [ ! -e "$JQ_FLAG" ]; then
    : > "$JQ_FLAG"; L="$(dirname "$last")/.receipt.lock"
    printf 'thief\n' > "$L"
    "$JQ_REAL" '.checks.thief = {cmd: "true", exit: 0, log: "x", at: "x"}' "$last" > "$last.thief" && mv "$last.thief" "$last"
    ( sleep 1; [ "$(cat "$L" 2>/dev/null)" = thief ] && rm -f "$L" ) &
  fi ;;
esac
exit $s
EOF
chmod +x "$JQD/jq"
seeded; (JQ_REAL=$(command -v jq) JQ_FLAG="$WS/jq-thief.done" PATH="$JQD:$PATH"; export JQ_REAL JQ_FLAG; in_r run --name mine -- true >/dev/null 2>&1); r=$?
[ "$r" = 0 ] && [ "$(jq -c '.checks | keys' "$(RJ)")" = '["mine","suite","thief"]' ] \
  && ok "a lock taken by another run before the rename: the write starts over and keeps the other run's entry" \
  || bad "token re-check" "rc=$r keys=$(jq -c '.checks | keys' "$(RJ)")"

# A tee that fails does not fail the run (0.68.12): the command's exit is recorded, its log says the output was not kept.
TEE1="$WS/tee-dies"; mkdir -p "$TEE1"; printf '#!/bin/sh\nexit 1\n' > "$TEE1/tee"; chmod +x "$TEE1/tee"
seeded; H=$(git -C "$R" rev-parse HEAD); L="$R/.cc-artifacts/task-runner/receipts/big-${H:0:12}.txt"
out=$(PATH="$TEE1:$PATH"; in_r run --name big -- seq 1 200000 2>&1 >/dev/null); r=$?
[ "$r" = 0 ] && [ "$(jq '.checks.big.exit' "$(RJ)")" = 0 ] && ok "a tee that dies at once: the command still exits 0 (no SIGPIPE) and is recorded" || bad "tee dies" "rc=$r out=<$out>"
[ "$(sed -n 2p "$L")" = "(output not kept: tee exited 1 writing the temp log)" ] && [ "$(tail -1 "$L")" = "exit 0" ] && [ "$(wc -l < "$L")" -eq 3 ] \
  && ok "its log names why it holds no output, and ends exit 0" || bad "tee dies log" "$(cat "$L" 2>&1)"
case "$out" in *"with no output in its log: tee exited 1"*) ok "and run says so on stderr" ;; *) bad "tee dies stderr" "<$out>" ;; esac
is_fresh "$R" "so the receipt reads fresh" big
TEE2="$WS/tee-fails"; mkdir -p "$TEE2"; printf '#!/bin/sh\ncat\nexit 1\n' > "$TEE2/tee"; chmod +x "$TEE2/tee"
seeded; H=$(git -C "$R" rev-parse HEAD); L="$R/.cc-artifacts/task-runner/receipts/lint-${H:0:12}.txt"
out=$(PATH="$TEE2:$PATH"; in_r run --name lint -- sh -c 'echo shown; exit 4' 2>/dev/null); r=$?
[ "$r" = 4 ] && [ "$out" = shown ] && [ "$(sed -n 2p "$L")" = "(output not kept: tee exited 1 writing the temp log)" ] && [ "$(tail -1 "$L")" = "exit 4" ] \
  && ok "a tee that fails its file but passes the output: shown, recorded, its log says why it is empty" || bad "tee fails file" "rc=$r out=<$out> log=$(cat "$L" 2>&1)"
seeded; out=$(TMPDIR="$WS/no-such-dir"; export TMPDIR; in_r run --name suite -- sh -c 'echo ran' 2>/dev/null); r=$?
[ "$r" = 0 ] && [ "$out" = ran ] && ok "a TMPDIR it cannot write still runs the command and exits with its status" || bad "no TMPDIR" "rc=$r out=<$out>"
err=$(TMPDIR="$WS/no-such-dir"; export TMPDIR; in_r run --name late -- true 2>&1 >/dev/null)
[ "$(printf '%s\n' "$err" | tail -n 1)" = "check-receipt: late exited 0; no receipt written: no temp file could be made in $WS/no-such-dir, so the working tree could not be read" ] \
  && [ "$(jq -c '.checks | keys' "$(RJ)")" = '["suite"]' ] && ok "and writes no receipt, naming the TMPDIR" || bad "no TMPDIR message" "<$err> keys=$(jq -c '.checks | keys' "$(RJ)")"
seeded; H=$(git -C "$R" rev-parse HEAD)
(CHECK_RECEIPT_TAIL_LINES=5; export CHECK_RECEIPT_TAIL_LINES; in_r run --name five -- seq 1 100 >/dev/null 2>&1)
L="$R/.cc-artifacts/task-runner/receipts/five-${H:0:12}.txt"
[ "$(sed -n 2p "$L")" = 96 ] && [ "$(wc -l < "$L")" -eq 7 ] && ok "CHECK_RECEIPT_TAIL_LINES=5 keeps the last five lines" || bad "tail lines" "$(cat "$L" 2>&1)"
out=$(CHECK_RECEIPT_TAIL_LINES=lots; export CHECK_RECEIPT_TAIL_LINES; in_r run --name x -- true 2>&1); r=$?
[ "$r" = 3 ] && case "$out" in *"CHECK_RECEIPT_TAIL_LINES takes a whole number"*) true ;; *) false ;; esac && ok "a CHECK_RECEIPT_TAIL_LINES that is no number is a usage error (exit 3)" || bad "tail lines usage" "rc=$r out=<$out>"

out=$(cd "$WS" || exit 1; "$CR" check --name suite); r=$?
[ "$r" = 1 ] && [ "$out" = "stale: not inside a git work tree" ] && ok "check outside a git work tree is stale, exit 1" || bad "no repo" "rc=$r out=<$out>"
seeded; out=$(check "$R" '../x'); r=$?
[ "$r" = 1 ] && case "$out" in "stale: usage error: "*) true ;; *) false ;; esac && ok "a check usage error is still stale, exit 1, never another code" || bad "check usage" "rc=$r out=<$out>"
in_r run --name suite >/dev/null 2>&1; r=$?
[ "$r" = 3 ] && ok "run with no command is a usage error (exit 3)" || bad "run usage" "rc=$r"
if command -v timeout >/dev/null 2>&1 || command -v gtimeout >/dev/null 2>&1; then
  seeded; in_r run --name suite --timeout 1 -- sleep 5 >/dev/null 2>&1; r=$?
  [ "$r" = 124 ] && ok "--timeout caps the command (exit 124)" || bad "timeout" "rc=$r"
  is_stale "$R" "and the capped run reads stale" "suite failed at"
else
  echo "SKIP: --timeout (no timeout or gtimeout here)"
fi

exit $rc
