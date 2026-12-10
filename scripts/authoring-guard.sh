#!/usr/bin/env bash
# authoring-guard.sh — repo PostToolUse hook on Edit/Write/MultiEdit, advisory and fail-open (any error exits 0): warns in-session on an over-budget SKILL.md, a non-functional .md in this repo's plugins/, or an edit that rewrote a skill, reference, command or agent shorter and lost a negation, condition word, binding modal, code span, number or link.
# Misses: worktrees and paths outside plugins/, Bash writes, a deletion or a longer rewrite (fidelity reads only shorter ones), a Write's earlier uncommitted edits (it reads against HEAD), and every other validate.sh check; it never blocks. All three come from scripts/lib/plugin-checks.sh; validate.sh shares the first two.
# Why, limits, history: rationale/derivations/scripts.md § scripts/authoring-guard.sh
{
  command -v jq >/dev/null 2>&1 || exit 0
  input=$(cat)
  file_path=$(printf '%s' "$input" | jq -r '.tool_input.file_path // empty' 2>/dev/null) || exit 0
  [ -n "$file_path" ] || exit 0

  root=$(cd "$(dirname "$0")/.." && pwd) || exit 0
  case "$file_path" in
    /*) abs="$file_path" ;;
    *)  abs="$root/$file_path" ;;
  esac

  # Only this repo's own top-level plugins/. Reject worktrees and out-of-repo paths.
  case "$abs" in
    "$root"/.claude/worktrees/*) exit 0 ;;
    "$root"/plugins/*) rel="${abs#"$root"/}" ;;
    *) exit 0 ;;
  esac

  . "$root/scripts/lib/plugin-checks.sh" 2>/dev/null || exit 0

  warns=""
  case "$rel" in
    plugins/*/skills/*/SKILL.md)
      v=$(pc_skill_budget "$abs" 2>/dev/null) || \
        warns="SKILL body over budget: $(printf '%s' "$v" | awk '{print $3" "$4}') ($rel) — 16,000 bytes / 300 chars per line"
      ;;
  esac
  case "$rel" in
    *.md)
      allow_md='^(README|CHANGELOG|ROADMAP)\.md$|^skills/[^/]+/SKILL\.md$|^skills/[^/]+/references/.+\.md$|^commands/[^/]+\.md$|^agents/[^/]+\.md$|^evals/.+\.md$'
      pc_doc_location "$rel" "$allow_md" >/dev/null 2>&1 || \
        warns="${warns:+$warns\n}Non-functional .md inside a plugin ($rel) — docs belong in .cc-artifacts/taskmaster/, not plugins/"
      ;;
  esac

  # Prose fidelity: an edit that rewrote model-read prose shorter and lost a negation, condition word, binding modal, code span, number or link.
  case "$rel" in
    plugins/*/skills/*/SKILL.md|plugins/*/skills/*/references/*.md|plugins/*/commands/*.md|plugins/*/agents/*.md)
      fo=$(mktemp) && fn=$(mktemp) && {
        if [ "$(printf '%s' "$input" | jq -r '.tool_name // empty')" = Write ]; then
          git -C "$root" show "HEAD:$rel" > "$fo" 2>/dev/null && cp "$abs" "$fn" 2>/dev/null \
            && [ "$(wc -c < "$fn")" -lt "$(wc -c < "$fo")" ] || : > "$fo"
        else
          pairs='[(if .tool_name == "MultiEdit" then (.tool_input.edits // []) else [.tool_input] end)[] | {o: (.old_string // ""), n: (.new_string // "")} | select((.n | test("\\S")) and ((.n | length) < (.o | length)))]'
          printf '%s' "$input" | jq -j "$pairs"' | map(.o) | join("\n")' > "$fo"
          printf '%s' "$input" | jq -j "$pairs"' | map(.n) | join("\n")' > "$fn"
        fi
        fid=""
        [ -s "$fo" ] && fid=$(pc_prose_fidelity "$fo" "$fn")
        if [ -n "$fid" ]; then
          # %b below reads backslashes, so a code span holding one is doubled first.
          fid=$(printf '%s\n' "$fid" | sed -e 's/\\/\\\\/g' -e 's/^fidelity-negation-dropped /negation: /' -e 's/^fidelity-condition-dropped /condition: /' \
            -e 's/^fidelity-modal-weakened /modal: /' -e 's/^fidelity-code-span-missing /code span: /' -e 's/^fidelity-number-missing /number: /' \
            -e 's/^fidelity-link-missing /link: /' | awk 'NR > 1 { printf "; " } { printf "%s", $0 }')
          warns="${warns:+$warns\n}Prose fidelity ($rel): this edit rewrote text shorter and lost $fid — put each back unless losing it was the point"
        fi
        rm -f "$fo" "$fn"
      }
      ;;
  esac

  [ -n "$warns" ] || exit 0
  msg=$(printf '[authoring-guard] %b' "$warns")
  jq -cn --arg c "$msg" '{hookSpecificOutput:{hookEventName:"PostToolUse",additionalContext:$c}}'
} 2>/dev/null
exit 0
