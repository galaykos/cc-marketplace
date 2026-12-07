#!/bin/bash
# lint-on-write.sh — PostToolUse on Write|Edit|MultiEdit: runs taskmaster's lints on the file just written under <project>/.cc-artifacts/taskmaster/ (specs/*.md but *-design.md: spec-ledger; tasks/<set>/00-INDEX.md: card-set; tasks/<set>/[0-9]*.md: card-shape, verify-teeth, card-paths, skills-stamp) and, on a lint's exit 2, returns block feedback carrying its FAIL lines (WARN and NOTE lines dropped). The write stands. Standing: gate on write.
# Misses: Bash writes (heredoc, > redirect, sed -i) and NotebookEdit; taskmaster-docs/ and .claude/taskmaster/; a model that ignores the feedback; a card edited after its index (card-set runs on index writes only). Silent: no jq, a missing lint, a lint exit other than 2, a killed run. No off switch.
# Why, limits, history: rationale/derivations/plugin-taskmaster.md § plugins/taskmaster/hooks/lint-on-write.sh

MAX_LINES=30
MAX_CHARS=400

{
  command -v jq >/dev/null 2>&1 || exit 0
  input=$(cat)
  tool=$(printf '%s' "$input" | jq -r '.tool_name // empty' 2>/dev/null) || exit 0
  case "$tool" in Write | Edit | MultiEdit) ;; *) exit 0 ;; esac
  path=$(printf '%s' "$input" | jq -r '.tool_input.file_path // empty' 2>/dev/null) || exit 0
  [ -n "$path" ] || exit 0
  case "$path" in
    /*) ;;
    *) cwd=$(printf '%s' "$input" | jq -r '.cwd // empty' 2>/dev/null); [ -n "$cwd" ] || exit 0; path="$cwd/$path" ;;
  esac
  p=$(realpath -m -s -- "$path" 2>/dev/null) && [ -n "$p" ] && path=$p

  case "$path" in */.cc-artifacts/taskmaster/*) ;; *) exit 0 ;; esac
  proj=${path%%/.cc-artifacts/taskmaster/*}
  rest=${path#"$proj"/.cc-artifacts/taskmaster/}
  # A case * crosses a slash, so deeper paths are ruled out first; 00-INDEX.md is the index, never a card.
  case "$rest" in
    specs/*/* | tasks/*/*/* | specs/*-design.md) exit 0 ;;
    specs/*.md) lints="spec-ledger" ;;
    tasks/*/00-INDEX.md) lints="card-set" ;;
    tasks/*/[0-9]*.md) lints="card-shape verify-teeth card-paths skills-stamp" ;;
    *) exit 0 ;;
  esac
  [ -n "$proj" ] && [ -d "$proj" ] && [ -f "$path" ] || exit 0

  plugin=$(cd "${CLAUDE_PLUGIN_ROOT:-$(dirname "$0")/..}" && pwd) || exit 0
  scripts="$plugin/scripts"
  found=""; failed=""
  for l in $lints; do
    s="$scripts/$l-lint.sh"
    [ -f "$s" ] || continue
    # From the project root, as a hand run there would be: card-paths and verify-teeth read paths against it.
    case "$l" in
      spec-ledger) out=$(cd "$proj" && "$BASH" "$s" --spec "$path" 2>&1 >/dev/null </dev/null) ;;
      card-set) out=$(cd "$proj" && "$BASH" "$s" --dir "$(dirname "$path")" 2>&1 >/dev/null </dev/null) ;;
      *) out=$(cd "$proj" && "$BASH" "$s" --card "$path" 2>&1 >/dev/null </dev/null) ;;
    esac
    [ $? -eq 2 ] || continue
    lines=$(printf '%s\n' "$out" | grep -vE '^[A-Za-z-]+: (WARN|warn|NOTE)([[:space:]]|$)' | sed '/^[[:space:]]*$/d')
    [ -n "$lines" ] || lines="$l: the lint exited 2 and printed no reason"
    found="$found$lines
"
    failed="$failed${failed:+, }$l"
  done
  [ -n "$found" ] || exit 0

  n=$(printf '%s' "$found" | grep -c .)
  shown=$(printf '%s' "$found" | head -n "$MAX_LINES" | cut -c1-"$MAX_CHARS")
  [ "$n" -gt "$MAX_LINES" ] && shown="$shown
... and $((n - MAX_LINES)) more: run the lint by hand to see them"
  hint=""
  case "$failed" in *spec-ledger*)
    hint="$hint An open UNKNOWN row is settled by asking the user (grill), never by rewriting its status." ;;
  esac
  case "$failed" in *verify-teeth*)
    hint="$hint The fix for each verify-teeth reason is in $plugin/skills/verify-teeth/SKILL.md." ;;
  esac
  rel=${path#"$proj"/}
  reason=$(printf '[taskmaster] %s fails %s on write; the file is saved as written. Fix it now: the lint runs again on your next Write or Edit of it. A FAIL you believe is false: leave the line and tell the user in one sentence which lint and why.%s\n%s' \
    "$rel" "$failed" "$hint" "$shown")
  jq -cn --arg r "$reason" '{decision:"block",reason:$r}'
} 2>/dev/null
exit 0
