#!/usr/bin/env bash
# Drives this plugin's scripts/phase.sh, its way to taskmaster's phase-sentinel.sh: a source-checkout round trip through the real writer,
# the block's fallback writing and clearing the same file, silently, when no taskmaster is installed, and commands/work.md writing and clearing through it. task-runner's phase.test.sh holds the resolver cases.
set -u
unset CLAUDE_PROJECT_DIR CLAUDE_CODE_SESSION_ID CLAUDE_CONFIG_DIR
here=$(cd "$(dirname "$0")" && pwd)
PLUGIN=$(cd "$here/../.." && pwd)
PH="$PLUGIN/scripts/phase.sh"
command -v git >/dev/null 2>&1 || { echo "SKIP: git not available"; exit 0; }

pass=0; fail=0
check() { if [ "$2" = "$3" ]; then echo "PASS: $1"; pass=$((pass + 1)); else echo "FAIL: $1 — want [$2], got [$3]"; fail=$((fail + 1)); fi; }
WS=$(mktemp -d); trap 'rm -rf "$WS"' EXIT
export HOME="$WS/home dir"; mkdir -p "$HOME/.claude/plugins/cache"
# PATH without claude: a directory holding it is replaced by links to everything else in it, so a jq or git beside it stays.
NOCLI=$(printf '%s' "$PATH" | tr ':' '\n' | { n=0; while IFS= read -r d || [ -n "$d" ]; do
  if [ -x "$d/claude" ]; then n=$((n + 1)); s="$WS/no cli $n"; mkdir -p "$s"
    for e in "$d"/*; do [ "${e##*/}" = claude ] || ln -s "$e" "$s/" 2>/dev/null; done; printf '%s:' "$s"
  else printf '%s:' "$d"; fi; done; }); NOCLI=${NOCLI%:}
PROJ="$WS/my proj"; mkdir -p "$PROJ/sub dir"; git -C "$PROJ" init -q
S="$PROJ/.cc-artifacts/cc-phase/S1.json"

if [ -f "$PLUGIN/../taskmaster/scripts/phase-sentinel.sh" ]; then
  (cd "$PROJ/sub dir" && PATH="$NOCLI" bash "$PH" write build --owner code-architecture:work --session S1 >/dev/null 2>&1); rc=$?
  check "source checkout: taskmaster's writer puts this session's build sentinel at the project root" "0 build|code-architecture:work" \
    "$rc $(sed -n 's/.*"phase":"\([^"]*\)","owner":"\([^"]*\)".*/\1|\2/p' "$S" 2>/dev/null)"
  (cd "$PROJ" && PATH="$NOCLI" bash "$PH" clear --session S1 >/dev/null 2>&1); rc=$?
  check "source checkout: clear removes it" "0 gone" "$rc $([ -e "$S" ] && echo kept || echo gone)"
else
  echo "SKIP: no source-checkout taskmaster beside this plugin (the round trip)"
fi

# Installed alone: <cache>/<marketplace>/code-architecture/<version>/, no taskmaster in the registry or the cache.
INST="$HOME/.claude/plugins/cache/mk/code-architecture/1.0.0/scripts/phase.sh"; mkdir -p "${INST%/*}"; cp "$PH" "$INST"
out=$(cd "$PROJ" && PATH="$NOCLI" bash "$INST" write build --owner code-architecture:work --session S1 2>&1); rc=$?
check "taskmaster not installed: no output, exit 0, the fallback writes this session's build sentinel" "0||build|code-architecture:work" \
  "$rc|$out|$(sed -n 's/.*"phase":"\([^"]*\)","owner":"\([^"]*\)".*/\1|\2/p' "$S" 2>/dev/null)"
out=$(cd "$PROJ" && PATH="$NOCLI" bash "$INST" clear --session S1 2>&1); rc=$?
check "taskmaster not installed: a clear removes it, as silently" "0||gone" "$rc|$out|$([ -e "$S" ] && echo kept || echo gone)"

# commands/work.md is what the model reads: both the write and the clear name this script, and it spells no sentinel JSON to write by hand.
C="$PLUGIN/commands/work.md"
w=$(grep -c 'scripts/phase.sh" write build --owner code-architecture:work --session "${CLAUDE_SESSION_ID}"' "$C")
c=$(grep -c 'scripts/phase.sh" clear --session "${CLAUDE_SESSION_ID}"' "$C")
j=$(grep -cE '\{"phase": ?"|phase-sentinel\.sh" (write|clear)' "$C")
check "commands/work.md writes and clears through scripts/phase.sh, never by hand" "1 1 0" "$w $c $j"

echo "---- phase.sh: $pass passed, $fail failed ----"
[ "$fail" -eq 0 ]
