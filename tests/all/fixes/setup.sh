# Sourced by every harness in this folder: the plugins of the runner's view, a scratch project, and the helpers they share. Run them with scripts/plugin-tests.sh.
# Each harness holds the fixes made in the ccm-* build between 2026-12-23 and 2026-12-29, one check per script or hook fix.
# Why, limits, history: rationale/derivations/scripts.md § tests/all/fixes/setup.sh
set -u
unset CLAUDE_PROJECT_DIR CLAUDE_PLUGIN_ROOT CLAUDE_PLUGIN_DATA CLAUDE_CODE_SESSION_ID
[ -d "${VIEW:-}/ccm-work" ] || { echo "FAIL: run through scripts/plugin-tests.sh, which sets VIEW"; exit 1; }
for tool in jq git python3 node; do command -v "$tool" >/dev/null 2>&1 || { echo "FAIL: $tool not on PATH"; exit 1; }; done
T=$(mktemp -d) || exit 2
# The guards treat a path under the temp root as scratch, so the project sits elsewhere.
mkdir -p "$HOME/.cache" && P=$(mktemp -d "$HOME/.cache/ccm-fixes.XXXXXX") || exit 2
trap 'rm -rf "${T:?}" "${P:?}"' EXIT
git -C "$P" init -q
pass=0; fail=0
ok() { pass=$((pass + 1)); }
bad() { fail=$((fail + 1)); printf 'FAIL %s: %s\n' "$1" "$(printf '%s' "$2" | head -c 600)"; }
finish() { printf '\n%s passed, %s failed\n' "$pass" "$fail"; [ "$fail" -eq 0 ] && [ "$pass" -gt 0 ]; }
work=$VIEW/ccm-work code=$VIEW/ccm-code design=$VIEW/ccm-design guard=$VIEW/ccm-guard updater=$VIEW/ccm-updater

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
# silent_on <name> <project> <file>...: a new session per file, and none of them draws the skill named by the first word.
silent_on() { local name=$1 d=$2 skill=$3 f out miss=""; shift 3; for f in "$@"; do put "$d/$f" 'x: 1\n'; out=$(S="s-$f" route "$d" "$f"); case "$out" in *"$skill"*) miss="$miss $f" ;; esac; done; [ -z "$miss" ] && ok || bad "$name" "$miss"; }
draws() { local name=$1 d=$2 skill=$3 f out miss=""; shift 3; for f in "$@"; do [ -f "$d/$f" ] || put "$d/$f" 'x: 1\n'; out=$(S="s-$f" route "$d" "$f"); case "$out" in *"$skill"*) ;; *) miss="$miss $f" ;; esac; done; [ -z "$miss" ] && ok || bad "$name" "$miss"; }
# ran <command>: what the nudge says after a shell command.
ran() { jq -cn --arg d "$g" --arg c "$1" '{session_id:("c"+$c),transcript_path:($d+"/"+($c|@base64)+".jsonl"),cwd:$d,hook_event_name:"PostToolUse",tool_name:"Bash",tool_input:{command:$c},tool_response:{stdout:"",stderr:"",interrupted:false}}' | CLAUDE_PLUGIN_ROOT="$guard/parts/skill-router" CLAUDE_PROJECT_DIR="$g" bash "$guard/parts/skill-router/hooks/route.sh" 2>&1; }
prime() { jq -cn --arg d "$1" '{session_id:"p",cwd:$d,source:"startup",hook_event_name:"SessionStart"}' | CLAUDE_PLUGIN_ROOT="$guard/parts/skill-router" CLAUDE_PROJECT_DIR="$1" bash "$guard/parts/skill-router/hooks/prime.sh" 2>&1; }
primes() { local name=$1 d=$2 out s miss=""; shift 2; out=$(prime "$d"); for s in "$@"; do case "$s" in -*) case "$out" in *"${s#-}"*) miss="$miss $s" ;; esac ;; *) case "$out" in *"$s"*) ;; *) miss="$miss $s" ;; esac ;; esac; done; [ -z "$miss" ] && ok || bad "$name" "$miss in $out"; }
