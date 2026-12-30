#!/usr/bin/env bash
# Harness for hooks/probe-guard.sh against real PreToolUse Bash payloads in a scratch repository.
# Load-bearing: a staged added `[DEBUG-` code line is noted (a systemMessage, no decision), also on --amend and on -a, and a .sh comment below its header; silent: unstaged, removed lines, git status and git log,
# a commit message naming the marker, a quoted -a, echo, the off switch, no repository, a bad payload, a doc (*.md, *.txt but CMakeLists.txt, CHANGELOG, .claude-plugin/plugin.json), a .sh file's leading # run (index; disk with -a; no fsmonitor; first 100 files).
set -u
here=$(cd "$(dirname "$0")" && pwd)
H="$here/../../hooks/probe-guard.sh"
[ -x "$H" ] || { printf 'FAIL: probe-guard.sh not executable\n'; exit 1; }
command -v jq >/dev/null 2>&1 || { printf 'SKIP: jq not installed\n'; exit 0; }
pass=0; fail=0
ok()  { printf 'PASS: %s\n' "$1"; pass=$((pass+1)); }
bad() { printf 'FAIL: %s\n' "$1"; fail=$((fail+1)); }
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
unset CC_PROBE_GUARD CLAUDE_PLUGIN_OPTION_CC_PROBE_GUARD

R="$T/repo"; mkdir -p "$R"
g() { git -C "$R" -c user.email=t@t -c user.name=t "$@"; }
hook() { # <command> [cwd]
  jq -cn --arg c "$1" --arg d "${2:-$R}" \
    '{session_id:"s1", transcript_path:"/tmp/t.jsonl", cwd:$d, permission_mode:"default", hook_event_name:"PreToolUse",
      tool_name:"Bash", tool_input:{command:$c, description:"check the tree, then commit"}, tool_use_id:"toolu_01"}' | bash "$H"
}
decision() { printf '%s' "$1" | jq -r '.hookSpecificOutput.permissionDecision // empty' 2>/dev/null; }
reason()   { printf '%s' "$1" | jq -r '.systemMessage // empty' 2>/dev/null; }
notes()  { [ -z "$(decision "$2")" ] && [ -n "$(reason "$2")" ] && ok "$1" || bad "$1 (got: $2)"; }
silent() { [ -z "$2" ] && ok "$1" || bad "$1 (got: $2)"; }
reset() { g reset -q --hard; g clean -qfd; }

g init -q -b main
printf 'def total(xs):\n    s = 0\n    for x in xs:\n        s += x\n    return s\n' > "$R/app.py"
printf 'print("[DEBUG-7c1e] old probe")\nkeep = 1\n' > "$R/old.py"
printf '# Notes\n' > "$R/notes.md"
g add -A; g commit -qm init

printf '== notes\n'
printf 'def total(xs):\n    s = 0\n    print("[DEBUG-a4f2] xs=", xs)\n    for x in xs:\n        s += x\n    return s\n' > "$R/app.py"
g add app.py
out=$(hook 'git commit -m "fix total"')
notes "a staged added [DEBUG- line is noted on git commit" "$out"
r=$(reason "$out")
case "$r" in *"app.py:3"*) ok "the note names the file and line" ;; *) bad "file:line (got: $r)" ;; esac
case "$r" in *"CC_PROBE_GUARD=off"*) ok "the note names the off switch" ;; *) bad "off switch (got: $r)" ;; esac
notes "git commit --amend with a staged marker is noted" "$(hook 'git commit --amend --no-edit')"
notes "a wrapped commit is noted (cd, env assignment, &&)" "$(hook "cd $R && GIT_AUTHOR_NAME=x git commit -qm wip")"
notes "a commit on a later line of the command is noted" "$(hook "$(printf 'npm test\ngit commit -m wip')")"
notes "git -C <dir> -c k=v commit is noted" "$(hook "git -C $R -c commit.gpgsign=false commit -m wip")"
mkdir -p "$R/src"; out=$(cd "$R/src" && hook 'git commit -m wip' "$R/src")
case "$(reason "$out")" in *"app.py:3"*) ok "from a subdirectory the whole index is read, paths from the root" ;; *) bad "subdir (got: $out)" ;; esac

printf '== silent\n'
for c in 'git status' 'git log --oneline -5' 'git diff --cached' 'git log --grep "git commit"' 'echo "git commit later"'; do
  silent "$c is silent with a staged marker" "$(hook "$c")"
done
reset
printf 'def total(xs):\n    print("[DEBUG-a4f2] unstaged")\n    return sum(xs)\n' > "$R/app.py"
printf 'x = 1\n' > "$R/other.py"; g add other.py
silent "an unstaged marker is silent" "$(hook 'git commit -m "add other"')"
silent "a quoted -a in the message is not -a" "$(hook 'git commit -m "rename -a flag"')"
notes "git commit -am stages the tracked marker, so it is noted" "$(hook 'git commit -am wip')"
notes "git commit --all is noted too" "$(hook 'git commit --all -m wip')"
silent "-ma is -m with the value a, not -a" "$(hook 'git commit -ma')"
silent "-uall is -u with the value all, not -a" "$(hook 'git commit -uall -m x')"
silent "-S0xa1b2 is -S with a key id, not -a" "$(hook 'git commit -S0xa1b2 -m x')"
reset
printf 'print("done")\nkeep = 1\n' > "$R/old.py"; g add old.py
silent "a marker in a removed line is silent, the added line beside it too" "$(hook 'git commit -m "drop probe"')"
reset
printf 'x = 2\n' > "$R/other.py"; g add other.py
silent "a commit message naming [DEBUG- is silent" "$(hook 'git commit -m "remove [DEBUG-a4f2] probes"')"
silent "a heredoc message naming [DEBUG- is silent" "$(hook "$(printf 'git commit -F- <<EOF\nstrip [DEBUG-a4f2] probes\nEOF')")"

printf '== caps, switch, fail-open\n'
reset
for i in 1 2 3 4 5 6 7; do printf 'log("[DEBUG-b%s]")\n' "$i" > "$R/f$i.js"; done
g add -A
r=$(reason "$(hook 'git commit -m wip')")
case "$r" in *"adds 7 line(s)"*"(+2 more)"*) ok "seven probes: the count, five names, +2 more" ;; *) bad "cap (got: $r)" ;; esac
silent "CC_PROBE_GUARD=off silences it" "$(CC_PROBE_GUARD=off hook 'git commit -m wip')"
silent "the /config option off silences it" "$(CLAUDE_PLUGIN_OPTION_CC_PROBE_GUARD=false hook 'git commit -m wip')"
for v in false FALSE False 0 no 'off '; do silent "CC_PROBE_GUARD='$v' silences it, the /config option on" "$(CC_PROBE_GUARD="$v" CLAUDE_PLUGIN_OPTION_CC_PROBE_GUARD=true hook 'git commit -m wip')"; done
notes "twin: CC_PROBE_GUARD=on beats the /config option off" "$(CC_PROBE_GUARD=on CLAUDE_PLUGIN_OPTION_CC_PROBE_GUARD=false hook 'git commit -m wip')"
mkdir -p "$T/plain"
silent "outside a repository it is silent" "$(hook 'git commit -m wip' "$T/plain")"
out=$(printf 'not json' | bash "$H"); rc=$?
[ -z "$out" ] && [ "$rc" = 0 ] && ok "a malformed payload fails open" || bad "malformed (rc=$rc out=$out)"
N="$T/new"; mkdir -p "$N"; git -C "$N" init -q -b main; printf 'p("[DEBUG-c0de]")\n' > "$N/a.js"; git -C "$N" add a.js
notes "a first commit (no HEAD) with a staged marker is noted, -a included" "$(hook 'git commit -am first' "$N")"

printf '== docs and shell headers skipped, code noted\n'
# stage <path> <printf format>: HEAD's tree plus that one file staged.
stage() { reset; mkdir -p "$(dirname "$R/$1")"; printf "$2" > "$R/$1"; g add -- "$1"; }
stage README.md '# Tool\nEvery probe is tagged `[DEBUG-a4f2]`, so cleanup is one grep.\n'
silent "a README.md line naming [DEBUG- is silent" "$(hook 'git commit -m docs')"
stage CHANGELOG.md '## 0.2.0\n- The guard notes a `[DEBUG-` line.\n'
silent "a CHANGELOG.md line naming [DEBUG- is silent" "$(hook 'git commit -m docs')"
stage CHANGELOG 'v2: notes [DEBUG- lines\n'
silent "a CHANGELOG with no extension is silent" "$(hook 'git commit -m docs')"
stage .claude-plugin/plugin.json '{"description": "Note a commit adding a [DEBUG- probe tag"}\n'
silent "a plugin.json naming [DEBUG- is silent" "$(hook 'git commit -m docs')"
stage docs/notes.txt 'grep for [DEBUG- before you push\n'
silent "a .txt line naming [DEBUG- is silent" "$(hook 'git commit -m docs')"
stage $'docs/caf\303\251.md' 'tag probes [DEBUG-\n'
silent "a non-ASCII .md name is silent" "$(hook 'git commit -m docs')"
stage $'hooks/caf\303\251.sh' '#!/bin/bash\n# notes [DEBUG- lines\nset -u\n'
silent "a non-ASCII .sh name's header is read: silent" "$(hook 'git commit -m docs')"
stage $'src/caf\303\251.js' 'console.log("[DEBUG-a1]")\n'
r=$(reason "$(hook 'git commit -m wip')")
case "$r" in *$'src/caf\303\251.js:1.'*) ok "a non-ASCII code file is noted under its own name" ;; *) bad "non-ASCII code name (got: $r)" ;; esac
stage hooks/guard.sh '#!/bin/bash\n# guard.sh — notes a line holding `[DEBUG-`\n\n# Misses: [DEBUG- in a variable\nset -u\nexit 0\n'
silent "a shell hook's leading # lines naming [DEBUG- are silent, a blank line among them" "$(hook 'git commit -m docs')"
stage hooks/guard.sh '#!/bin/bash\n# guard.sh — header\nset -u\necho "[DEBUG-a4f2] x=$x" >&2\n'
r=$(reason "$(hook 'git commit -m wip')")
case "$r" in *"adds 1 line(s)"*"hooks/guard.sh:4"*) ok "a .sh code line with [DEBUG- below the header is noted" ;; *) bad "sh code line (got: $r)" ;; esac
stage hooks/guard.sh '#!/bin/bash\n# header\nset -u\n# echo "[DEBUG-a4f2] x"\n'
notes "a .sh comment below the first code line is noted: only the leading run is skipped" "$(hook 'git commit -m wip')"
stage src/probe.js 'console.log("[DEBUG-a4f2]", xs)\n'
notes "a .js code line with [DEBUG- is noted" "$(hook 'git commit -m wip')"
stage package.json '{"scripts": {"dbg": "echo [DEBUG-a4f2]"}}\n'
notes "a .json other than plugin.json is read as code" "$(hook 'git commit -m wip')"
reset
printf '# Tool\n`[DEBUG-a4f2]` tags every probe\n' > "$R/README.md"; printf 'console.log("[DEBUG-a4f2]")\n' > "$R/app.js"; g add -A
r=$(reason "$(hook 'git commit -m wip')")
case "$r" in *README*) bad "doc beside code: README.md named (got: $r)" ;; *"adds 1 line(s)"*"app.js:1"*) ok "a doc beside code: only the code line is counted and named" ;; *) bad "doc beside code (got: $r)" ;; esac
stage hooks/guard.sh 'set -u\n# [DEBUG-a4f2] after code\n'
printf '# header\n# [DEBUG-a4f2] after code\n' > "$R/hooks/guard.sh"
notes "the header is read from the index, not the disk: a staged marker after code is noted" "$(hook 'git commit -m wip')"
reset
mkdir -p "$R/hooks"; printf '#!/bin/bash\nset -u\n' > "$R/hooks/tracked.sh"; g add hooks/tracked.sh; g commit -qm tracked
printf '#!/bin/bash\n# tracked.sh — notes [DEBUG- lines\nset -u\n' > "$R/hooks/tracked.sh"
silent "with -a the header is read from the working tree: a new header line naming [DEBUG- is silent" "$(hook 'git commit -am doc')"
printf '#!/bin/bash\nset -u\necho "[DEBUG-a4f2]"\n' > "$R/hooks/tracked.sh"
notes "with -a a .sh code line with [DEBUG- is noted" "$(hook 'git commit -am wip')"
reset
cp "$H" "$R/hooks/probe-guard.sh"; g add hooks/probe-guard.sh; g commit -qm hook
sed '2s/PreToolUse on Bash/PreToolUse on Bash (edited)/' "$H" > "$R/hooks/probe-guard.sh"; g add hooks/probe-guard.sh
case "$(git -C "$R" diff --cached -U0)" in *'+# probe-guard.sh'*'[DEBUG-'*) ;; *) bad "own-header fixture: line 2 no longer names [DEBUG-" ;; esac
silent "an edit to this hook's own header line naming [DEBUG- is silent" "$(hook 'git commit -m "hook header"')"
stage 'docs/User Guide.md' '# Guide\nTag probes [DEBUG-a1]\n'
silent "a .md whose path holds a space is silent (git ends its +++ line with a tab)" "$(hook 'git commit -m docs')"
stage 'hooks/my hook.sh' '#!/bin/bash\n# my hook.sh — notes [DEBUG- lines\nset -u\n'
silent "a .sh header in a path holding a space is silent" "$(hook 'git commit -m docs')"
stage 'src/my probe.js' 'console.log("[DEBUG-a1]")\n'
r=$(reason "$(hook 'git commit -m wip')")
case "$r" in *"src/my probe.js:1."*) ok "a code file whose path holds a space is noted, named without git's tab" ;; *) bad "spaced code path (got: $r)" ;; esac
stage CMakeLists.txt 'message(STATUS "[DEBUG-a1] x=${X}")\n'
notes "CMakeLists.txt is code, not a .txt doc: noted" "$(hook 'git commit -m wip')"
stage scripts/CHANGELOG-gen.sh 'echo "[DEBUG-a1] building"\n'
notes "a script whose name starts with CHANGELOG is code: noted" "$(hook 'git commit -m wip')"
stage src/plugin.json '{"debug": "[DEBUG-a1]"}\n'
notes "a plugin.json outside .claude-plugin/ is read as code" "$(hook 'git commit -m wip')"
stage hooks/guard.sh '#!/bin/bash\n# notes [DEBUG- lines\nset -u\n'
git -C "$R" config core.fsmonitor "touch $T/fsmonitor-add; false"; g add hooks/guard.sh
git -C "$R" config core.fsmonitor "touch $T/fsmonitor-control; false"
git -C "$R" cat-file blob :0:hooks/guard.sh >/dev/null 2>&1
git -C "$R" config core.fsmonitor "touch $T/fsmonitor-hook; false"
out=$(hook 'git commit -m doc'); git -C "$R" config --unset core.fsmonitor
if [ -e "$T/fsmonitor-control" ]; then
  ok "control: this git runs core.fsmonitor on the same index read without the override"
  [ ! -e "$T/fsmonitor-hook" ] && ok "a repository's core.fsmonitor command is not run by the header read" || bad "core.fsmonitor ran from the hook"
else
  printf 'SKIP: this git runs no core.fsmonitor on a cat-file index read, so the fsmonitor case is NOT exercised\n'
fi
silent "with core.fsmonitor set the header line is still silent" "$out"
reset
mkdir -p "$R/many"; i=1
while [ "$i" -le 101 ]; do printf '#!/bin/bash\n# notes [DEBUG- lines\n' > "$R/many/h$(printf '%03d' "$i").sh"; i=$((i + 1)); done
g add -A
r=$(reason "$(hook 'git commit -m docs')")
case "$r" in *"adds 1 line(s)"*"many/h101.sh:2."*) ok "headers past MAX_HEADER_READS (100 .sh files) are read as code: only the 101st is noted" ;; *) bad "header-read cap (got: $r)" ;; esac

S="$here/../../../../skills/systematic-debugging/SKILL.md"
grep -q 'a hook notes one (a note, never a block)' "$S" && ! grep -qiE 'hook (asks|blocks|denies)' "$S" \
  && ok "the skill describes this hook as it behaves: a note, never an ask" || bad "systematic-debugging SKILL.md misdescribes the probe hook"

printf '\n%d passed, %d failed\n' "$pass" "$fail"
[ "$fail" = 0 ]
