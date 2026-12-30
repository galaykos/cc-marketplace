#!/bin/bash
# PostToolUse on Agent/Task/Skill in a registered run: records that a dispatch carrying RV-CARD, RV-RANGE, RT-LENS or RT-CRITIC was made (rv/, rt/ records the gate counts; every RV-CARD and RV-RANGE id; the first RT-LENS, else the first RT-CRITIC) and saves a completed call's returned text whole to return-<id>@<type>.md (64 KiB cap); silent.
# Misses: whether the subagent read anything or was the right one; a critic whose prompt quotes an RT-LENS marker (read as that lens); a marker outside tool_input; a return with no completed content[].text (background launch; hand-back and Skill returns never probed: no RV-RANGE file). Fails open.
# Why, limits, history: rationale/derivations/plugin-task-runner.md § plugins/task-runner/hooks/rv-observe.sh

# Shared block templates/blocks/state-root.md — edit there, re-paste byte-for-byte.
# Why, limits, history: rationale/derivations/templates-and-blocks.md § templates/blocks/state-root.md
# cc_state_root <cwd> prints the root that holds hook state: the git toplevel above <cwd>, else
# CLAUDE_PROJECT_DIR when <cwd> is under it, else <cwd>. A <cwd> that no longer exists: no output, status 1.
# --show-cdup, not --show-toplevel: git resolves a symlinked /tmp there, breaking the caller's path-prefix compares. A <cwd> that is a link into
# a work tree: the parent of <cwd> that is git's toplevel, as <cwd> spells it, else (a link from outside it) its real path.
cc_state_root() {
  [ -n "$1" ] && [ -d "$1" ] || return 1
  local up top d pd="${CLAUDE_PROJECT_DIR:-}"; pd="${pd%/}"
  if up=$(git -C "$1" rev-parse --show-cdup 2>/dev/null); then
    [ -n "$up" ] || { printf '%s\n' "$1"; return 0; }
    if top=$(CDPATH= cd -- "$1/$up" 2>/dev/null && pwd); then
      # The shell's .. leaves a link by the link's own path, git's by the directory it names.
      if ! [ "$top" -ef "$1/$up" ]; then
        d="$1"
        while [[ "$d" == ?*/* ]]; do
          d="${d%/*}"
          [ "$d" -ef "$1/$up" ] && { printf '%s\n' "$d"; return 0; }
        done
        top=$(CDPATH= cd -P -- "$1/$up" 2>/dev/null && pwd -P) || top="$1"
      fi
      printf '%s\n' "$top"; return 0
    fi
  fi
  if [ -n "$pd" ] && [ -d "$pd" ]; then
    case "$1/" in "$pd"/*) printf '%s\n' "$pd"; return 0 ;; esac
  fi
  printf '%s\n' "$1"
}

# Plugins before 2026-11-14 kept run state in .claude/task-runner/: copied once while the new dir is absent, never iso/ (git worktrees), the old dir left as it was.
tr_state_dir() {
  local new="$1/.cc-artifacts/task-runner" old="$1/.claude/task-runner" tmp="$1/.cc-artifacts/.task-runner.$$" e
  if [ ! -d "$new" ] && [ -d "$old" ] && mkdir -p "$tmp" 2>/dev/null; then
    for e in "$old"/* "$old"/.[!.]*; do
      [ -e "$e" ] && [ "${e##*/}" != iso ] || continue
      cp -Rp "$e" "$tmp/" 2>/dev/null || :
    done
    [ -d "$new" ] || mv "$tmp" "$new" 2>/dev/null || :
    rm -rf "$tmp"
  fi
  printf '%s\n' "$new"
}

{
  command -v jq >/dev/null 2>&1 || exit 0

  input=$(cat)
  cwd=$(printf '%s' "$input" | jq -r '.cwd // empty' 2>/dev/null)
  [ -n "$cwd" ] || exit 0
  root=$(cc_state_root "$cwd") || exit 0

  # A closed-run.json is a run between its closing rename and ccm-guard's last read: a review then still counts.
  tr=$(tr_state_dir "$root")
  [ -r "$tr/active-run.json" ] || [ -r "$tr/closed-run.json" ] || exit 0

  # The whole tool_input, not `prompt` alone: a dispatch shape carrying the marker elsewhere still counts.
  blob=$(printf '%s' "$input" | jq -r '.tool_input // {} | tostring' 2>/dev/null)

  record() { # record <subdir> <prefix> <id> [<suffix>]
    case "$3" in '' | *[!a-zA-Z0-9._-]*) return 0 ;; esac
    case "${4:-}" in *[!a-zA-Z0-9._@-]*) return 0 ;; esac
    d="$tr/$1"
    mkdir -p "$d" 2>/dev/null || return 0
    [ -w "$d" ] || return 0
    # Idempotent by id: several reviewers dispatch per card, and the gate counts one record per card.
    printf '{"id":"%s","dispatched":true}\n' "$3" > "$d/$2-$3${4:-}.json" 2>/dev/null
  }

  # The returned text, whole: the orchestrator's context may hold a cut-off copy. Host 2.1.337, probed 2026-12-06: a completed Agent call
  # carries tool_response.content[].text; a background launch (status async_launched) carries none, so nothing is written for it.
  text=$(printf '%s' "$input" | jq -r '[.tool_response | objects | select((.status // "completed") == "completed") | .content | arrays | .[] | select(.type == "text") | .text] | join("\n")' 2>/dev/null)
  keep() { # keep <subdir> <name> [<suffix>]: return-<name><suffix>.md, replaced whole, cut at 64 KiB, on a whole UTF-8 character, with a marker; a call with no text removes the earlier round's file
    case "$2" in '' | *[!a-zA-Z0-9._-]*) return 0 ;; esac
    case "${3:-}" in *[!a-zA-Z0-9._@-]*) return 0 ;; esac
    local d="$tr/$1" f n cut=65536 b
    f="$d/return-$2${3:-}.md"
    [ -n "$text" ] || { rm -f "$f" 2>/dev/null; return 0; }
    mkdir -p "$d" 2>/dev/null && [ -w "$d" ] || return 0
    n=$(printf '%s' "$text" | wc -c | tr -d ' ')
    # A first dropped byte of 10xxxxxx (128-191) continues a character: step back to the byte that starts it.
    while [ "$n" -gt "$cut" ] && [ "$cut" -gt 65532 ]; do
      b=$(printf '%s' "$text" | tail -c "+$((cut + 1))" | head -c 1 | od -An -tu1 | tr -d ' ')
      [ "${b:-0}" -ge 128 ] && [ "$b" -lt 192 ] || break
      cut=$((cut - 1))
    done
    { printf '%s' "$text" | head -c "$cut"; printf '\n'; [ "$n" -le "$cut" ] || printf '[cut by rv-observe: first %s of %s bytes]\n' "$cut" "$n"; } > "$f.tmp.$$" 2>/dev/null && mv -f "$f.tmp.$$" "$f" 2>/dev/null
    rm -f "$f.tmp.$$" 2>/dev/null
  }

  # Every marker in the call, not the first: one dispatch can review several cards.
  # A sentence's full stop is not part of the id: "RV-CARD: 05." records 05.
  ids() { printf '%s' "$blob" | grep -oE "$1: ?$2" | sed -E "s/^$1: ?//; s/[.]+\$//" | sort -u; } # ids <marker> <id-regex>
  # One refuter per dispatch: candor counts rt-lens records as refuters, so a call naming three lenses is still one agent.
  first() { printf '%s' "$blob" | grep -oE "$1: ?$2" | head -1 | sed -E "s/^$1: ?//; s/[.]+\$//"; } # first <marker> <id-regex>

  # One file per card and reviewer type too: the completion clause asks for ui-ux-reviewer by name on a UI card.
  t=$(printf '%s' "$input" | jq -r '.tool_input.subagent_type // empty' 2>/dev/null | tr ':' '.')
  for v in $(ids RV-CARD '[a-zA-Z0-9._-]{1,64}'); do
    record rv rv-seen "$v"
    [ -z "$t" ] || record rv rv-agent "$v" "@$t"
    keep rv "$v" "${t:+@$t}"
  done
  for v in $(ids RV-RANGE '[0-9a-f]{7,40}'); do record rv range "$v"; done
  # A call is one red-team agent, its lens or else the critic.
  lens=$(first RT-LENS '[a-zA-Z0-9._-]{1,64}')
  if [ -n "$lens" ]; then
    record rt rt-lens "$lens"; keep rt "lens-$lens" "${t:+@$t}"
  else
    critic=$(first RT-CRITIC '[a-zA-Z0-9._-]{1,64}')
    [ -z "$critic" ] || { record rt rt-critic "$critic"; keep rt "critic-$critic" "${t:+@$t}"; }
  fi
} 2>/dev/null
exit 0
