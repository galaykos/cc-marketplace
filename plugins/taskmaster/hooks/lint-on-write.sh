#!/bin/bash
# lint-on-write.sh — PostToolUse on Write|Edit|MultiEdit under <project>/.cc-artifacts/taskmaster/: a spec (specs/*.md holding an "## Ambiguity ledger" heading, or not named *-design.md) -> spec-ledger; tasks/<set>/00-INDEX.md -> card-set and index, except while task-runner's active-run.json names that index for this session; a card (tasks/<set>/[0-9]*.md but 00-*, holding a <card> or **Verify:** line or named by 00-INDEX.md) -> card-shape, verify-teeth, card-paths, skills-stamp. A lint's exit 2 beside a "<lint>: " line that is no WARN or NOTE returns block feedback with its FAIL lines (WARN and NOTE dropped); any other exit but 0 or 3, and an exit 2 with no such line, blocks as "the <lint> lint crashed (exit N)" (a FAIL line printed before the crash still counts as a FAIL); the write stands. Off: CC_TASKMASTER_LINT=off (unset: /config option cc_taskmaster_lint). Standing: gate on write.
# Misses: Bash writes (heredoc, > redirect, sed -i) and NotebookEdit; taskmaster-docs/, .claude/taskmaster/, a Windows path, a '..' segment where GNU realpath is missing; a model that ignores the feedback; a card edited after its index; a card with neither line that its index does not name yet; a *-design.md spec with no ledger heading; an index a run holds for this session: one registered with no session_id (it holds every session), a payload with no session_id, a run this session left registered (aborted), until the session ends; a lint that exits 2 after a FAIL line (its crash goes unnamed). False fire: after an id change (/clear) the run's own index draws feedback. Silent: no jq, a missing lint, a lint's exit 3 (usage), a killed run.
# Why, limits, history: rationale/derivations/plugin-taskmaster.md § plugins/taskmaster/hooks/lint-on-write.sh

# Shared block templates/blocks/option-resolver.md — edit there, re-paste byte-for-byte.
# Why, limits, history: rationale/derivations/templates-and-blocks.md § templates/blocks/option-resolver.md
# cc_option <ENV_NAME> <default> [<level-file>] prints, status 0, the first non-empty of: variable ENV_NAME,
# <level-file>'s first word, option CLAUDE_PLUGIN_OPTION_<ENV_NAME> (true/false as on/off), <default>.
# The host exports only SAVED options, so <default> must equal the manifest's default.
# Misses: a malformed name, which yields <default>; a variable passed instead of a literal name; a value outside the vocabulary.
cc_option() {
  local v="" opt
  case "${1:-}" in '' | [0-9]* | *[!A-Za-z0-9_]*) printf '%s\n' "${2:-}"; return 0 ;; esac
  v="${!1:-}"
  if [ -z "$v" ] && [ -n "${3:-}" ] && [ -f "$3" ] && [ -r "$3" ]; then
    read -r v _ 2>/dev/null < "$3" || :
  fi
  if [ -z "$v" ]; then
    opt="CLAUDE_PLUGIN_OPTION_$1"; v="${!opt:-}"
    case "$v" in true) v=on ;; false) v=off ;; esac
  fi
  [ -n "$v" ] || v="${2:-}"
  printf '%s\n' "$v"
  return 0
}

MAX_LINES=30
MAX_CHARS=400

run_owns() {
  local r f idx want owner
  want="$(cd "$(dirname "$1")" 2>/dev/null && pwd -P)/$(basename "$1")"
  for r in "$proj" "$(git -C "$proj" rev-parse --show-toplevel 2>/dev/null)"; do
    f="$r/.cc-artifacts/task-runner/active-run.json"
    [ -n "$r" ] && [ -r "$f" ] || continue
    idx=$(jq -r '.index_path // empty' "$f" 2>/dev/null)
    [ -n "$idx" ] || continue
    case "$idx" in /*) ;; *) idx="$r/$idx" ;; esac
    [ "$(cd "$(dirname "$idx")" 2>/dev/null && pwd -P)/$(basename "$idx")" = "$want" ] || continue
    # register-run.sh records the owning session and moves it on a resume; a run another session left behind (aborted, never closed) is no owner.
    owner=$(jq -r '.session_id // empty' "$f" 2>/dev/null)
    [ -z "$owner" ] || [ -z "$sid" ] || [ "$owner" = "$sid" ] && return 0
  done
  return 1
}

{
  case "$(cc_option CC_TASKMASTER_LINT on)" in off) exit 0 ;; esac
  command -v jq >/dev/null 2>&1 || exit 0
  input=$(cat)
  tool=$(printf '%s' "$input" | jq -r '.tool_name // empty' 2>/dev/null) || exit 0
  # context-key-ok: session_id is data, compared with the run owner register-run.sh records (CLAUDE_CODE_SESSION_ID); a run's subagents share it on purpose.
  sid=$(printf '%s' "$input" | jq -r '.session_id // empty' 2>/dev/null)
  case "$tool" in Write | Edit | MultiEdit) ;; *) exit 0 ;; esac
  path=$(printf '%s' "$input" | jq -r '.tool_input.file_path // empty' 2>/dev/null) || exit 0
  [ -n "$path" ] || exit 0
  case "$path" in
    /*) ;;
    *) cwd=$(printf '%s' "$input" | jq -r '.cwd // empty' 2>/dev/null); [ -n "$cwd" ] || exit 0; path="$cwd/$path" ;;
  esac
  # Folded in plain bash so they route where GNU realpath -m is missing (macOS); realpath then also folds '..'.
  one=/; two=//; dot=/./
  while :; do
    case "$path" in *"$dot"*) path=${path//"$dot"/$one} ;; *"$two"*) path=${path//"$two"/$one} ;; *) break ;; esac
  done
  p=$(realpath -m -s -- "$path" 2>/dev/null) && [ -n "$p" ] && path=$p

  case "$path" in */.cc-artifacts/taskmaster/*) ;; *) exit 0 ;; esac
  proj=${path%%/.cc-artifacts/taskmaster/*}
  rest=${path#"$proj"/.cc-artifacts/taskmaster/}
  [ -n "$proj" ] && [ -d "$proj" ] && [ -f "$path" ] || exit 0
  dir=$(dirname "$path"); base=$(basename "$path"); index="$dir/00-INDEX.md"
  # A case * crosses a slash, so deeper paths are ruled out first.
  case "$rest" in
    specs/*/* | tasks/*/*/*) exit 0 ;;
    specs/*.md)
      # grill's spec carries the ledger heading, a brainstorm design doc does not; a spec that lost it is linted unless named like a design doc.
      case "$base" in *-design.md) grep -qiE '^##+[[:space:]]+ambiguity ledger' "$path" || exit 0 ;; esac
      lints="spec-ledger" ;;
    tasks/*/00-INDEX.md)
      # During a run task-runner edits its own index (status cells, waves) and the cards are frozen: feedback there has no taker.
      run_owns "$path" && exit 0
      lints="card-set index" ;;
    tasks/*/00-*) exit 0 ;;
    tasks/*/[0-9]*.md)
      # A card: a <card> or **Verify:** line, or named by the index (file name, or its number opening a row). card-lint-observe matches the name as a substring, so the two can disagree.
      n=${base%%-*}; case "$n" in '' | *[!0-9]*) ;; *) n="0*$((10#$n))" ;; esac
      # The file name counts as a whole name only (1-a.md is not named by 11-a.md; _03-c.md_ italics is); a number counts only when it is digits.
      esc=$(printf '%s' "$base" | LC_ALL=C sed 's/[][\.*^$+?(){}|]/\\&/g')
      grep -Eq '^<card( |>)|\*\*Verify:\*\*' "$path" \
        || LC_ALL=C grep -Eq -- "(^|[^A-Za-z0-9.-])$esc([^A-Za-z0-9-]|$)" "$index" \
        || { case "$n" in 0\**) grep -Eq "^[[:space:]]*\|[[:space:]]*$n[[:space:]]*\|" "$index" ;; *) false ;; esac; } || exit 0
      lints="card-shape verify-teeth card-paths skills-stamp" ;;
    *) exit 0 ;;
  esac

  plugin=$(cd "${CLAUDE_PLUGIN_ROOT:-$(dirname "$0")/..}" && pwd) || exit 0
  scripts="$plugin/scripts"
  found=""; failed=""; crashed_only=""; partial=""
  for l in $lints; do
    s="$scripts/$l-lint.sh"
    [ -f "$s" ] || continue
    # From the project root, as a hand run there would be: card-paths and verify-teeth read paths against it.
    case "$l" in
      spec-ledger) out=$(cd "$proj" && "$BASH" "$s" --spec "$path" 2>&1 >/dev/null </dev/null) ;;
      card-set) out=$(cd "$proj" && "$BASH" "$s" --dir "$dir" 2>&1 >/dev/null </dev/null) ;;
      index) out=$(cd "$proj" && "$BASH" "$s" --index "$path" 2>&1 >/dev/null </dev/null) ;;
      *) out=$(cd "$proj" && "$BASH" "$s" --card "$path" 2>&1 >/dev/null </dev/null) ;;
    esac
    rc=$?
    # 0 clean, 3 usage: no feedback. Anything else is a crash, an exit 2 included unless it printed a FAIL line (bash's syntax-error status is 2).
    case "$rc" in 0 | 3) continue ;; esac
    # LC_ALL=C throughout (and grep -a): a lint quoting a Latin-1 byte must not make grep call it binary or BSD sed and cut stop.
    lines=$(printf '%s\n' "$out" | LC_ALL=C grep -a -vE '^[A-Za-z-]+: (WARN|warn|NOTE)([[:space:]]|$)' | LC_ALL=C sed '/^[[:space:]]*$/d')
    case "
$lines" in *"
$l: "*) has_fail=1 ;; *) has_fail=0 ;; esac
    if [ "$rc" = 2 ] && [ "$has_fail" = 1 ]; then
      failed="$failed${failed:+, }$l"
    else
      # A FAIL line printed before the crash is still a finding on the file: that lint counts as failing too, so its fix hints ride along.
      if [ "$has_fail" = 1 ]; then failed="$failed${failed:+, }$l"; partial="$partial${partial:+, }$l"; else crashed_only="$crashed_only${crashed_only:+, }$l"; fi
      lines="the $l lint crashed (exit $rc)${lines:+
$lines}"
    fi
    found="$found$lines
"
  done
  [ -n "$found" ] || exit 0

  n=$(printf '%s' "$found" | LC_ALL=C grep -a -c .)
  shown=$(printf '%s' "$found" | head -n "$MAX_LINES" | LC_ALL=C cut -c1-"$MAX_CHARS")
  [ "$n" -gt "$MAX_LINES" ] && shown="$shown
... and $((n - MAX_LINES)) more: run the lint by hand to see them"
  hint=""
  case "$found" in *"spec-ledger: open-unknown"*)
    hint="$hint An open UNKNOWN row is settled by asking the user (grill), never by rewriting its status." ;;
  esac
  [ -z "$partial" ] || hint="$hint A lint that crashed after its FAIL lines ($partial): fix those lines, which may be only part of its findings, and tell the user it crashed."
  [ -z "$failed" ] || [ -z "$crashed_only" ] || hint="$hint A crashed lint ($crashed_only) gave no verdict on the file: tell the user which one rather than change the file to quiet it."
  case "$failed" in *verify-teeth*)
    hint="$hint The fix for each verify-teeth reason is in $plugin/skills/verify-teeth/SKILL.md." ;;
  esac
  case "$failed" in *index*)
    hint="$hint The index's form is $plugin/skills/task-cards/references/index-grammar.md: task-runner, candor and overseer read only that form." ;;
  esac
  case "$failed" in *card-set*)
    hint="$hint card-set's fixes land in the cards it names; it runs again on the next write of 00-INDEX.md, or by hand ($(printf '%q' "$scripts/card-set-lint.sh") --dir $(printf '%q' "$dir"))."
    pending=""
    # A card file name, not a date: a '-' before the number, or an '_' after a digit (2026-12-07-x.md, 2026_12_07-x.md), disqualifies it; _02-b.md_ italics does not.
    for m in $(printf '%s\n' "$found" | LC_ALL=C sed -nE 's/.* ([0-9]+), which has no card$/\1/p' | sort -un); do
      grep -Eq "^[[:space:]]*\|[[:space:]]*0*$m[[:space:]]*\||(^|^_|[^0-9A-Za-z_-]|[^0-9]_)0*$m-[A-Za-z0-9._-]*\.md" "$index" && pending="$pending${pending:+, }$m"
    done
    case "$pending" in *,*) pending="cards $pending" ;; ?*) pending="card $pending" ;; esac
    [ -z "$pending" ] || hint="$hint The index lists cards not written yet ($pending): a 'which has no card' line about them clears once they exist, so write them rather than drop a correct <depends-on> or consumer." ;;
  esac
  rel=${path#"$proj"/}
  if [ -n "$failed" ]; then
    lead="$rel fails $failed${crashed_only:+, $crashed_only} on write; the file is saved as written. Fix it now: a card or spec lint runs again on your next Write or Edit of that file. A FAIL you believe is false: leave the line and tell the user in one sentence which lint and why"
  else
    case "$crashed_only" in *,*) what="$crashed_only lints" ;; *) what="$crashed_only lint" ;; esac
    lead="the $what crashed on $rel; no verdict on the file, which is saved as written. Tell the user which lint crashed, and leave the file as it is unless you see a fault in it yourself"
  fi
  reason=$(printf '[taskmaster] %s; CC_TASKMASTER_LINT=off turns these lints off.%s\n%s' "$lead" "$hint" "$shown")
  jq -cn --arg r "$reason" '{decision:"block",reason:$r}'
} 2>/dev/null
exit 0
