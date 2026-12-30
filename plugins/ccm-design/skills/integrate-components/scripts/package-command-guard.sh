#!/bin/bash
# package-command-guard.sh — PreToolUse on Bash. Denies `npx|bunx|npm exec astryx` when no package.json up the tree declares @astryxdesign/cli, and `pnpm dlx|yarn dlx astryx` or `astryx@<ver>` always (registry fetches). Notes to the user and the model (never a decision), after copying package.json and the lockfile (from a workspace root, every package.json under it) to its state dir for an exact undo, when an npm/pnpm/yarn/bun install names primereact bare, @latest or @11, @primereact/ui, or @primeuix/themes bare, @latest or @3, while the nearest lockfile resolves primereact 10.x.
# Misses: a second noted install replaces the copy; hand edits to package.json, npm update, ncu, Renovate, bun.lockb, `npx -p`, a cd it cannot follow, and a CLI declared but not yet installed. Fails open: no jq, no verdict; always exits 0.
# Why, limits, history: rationale/derivations/plugin-ui-libraries.md § plugins/ui-libraries/hooks/package-command-guard.sh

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

# Shared block templates/blocks/plugin-state.md — edit there, re-paste byte-for-byte.
# Why, limits, history: rationale/derivations/templates-and-blocks.md § templates/blocks/plugin-state.md
# cc_plugin_state <root> <name> prints the plugin's own state dir for <root>, a cc_state_root result:
# CLAUDE_PLUGIN_DATA/<basename>-<cksum>/<name> if non-empty, else <root>/.cc-artifacts/<name>. Status 0; creates nothing.
# The host keeps one data dir per plugin id, not per project (2.1.282); LC_ALL=C: a UTF-8 tr stops at an invalid byte.
# Misses: state another plugin, a skill or the user reads must not use it; an event lacking the variable uses the repo.
cc_plugin_state() {
  local key sum
  if [ -n "${CLAUDE_PLUGIN_DATA:-}" ]; then
    key=$(printf '%s' "$(basename -- "$1")" | LC_ALL=C tr -c 'A-Za-z0-9_-' '-')
    sum=$(printf '%s' "$1" | cksum | cut -d' ' -f1)
    printf '%s/%s-%s/%s\n' "${CLAUDE_PLUGIN_DATA%/}" "$key" "$sum" "$2"
  else
    printf '%s/.cc-artifacts/%s\n' "$1" "$2"
  fi
  return 0
}

command -v jq >/dev/null 2>&1 || exit 0
{
  input=$(cat)
  cmd=$(printf '%s' "$input" | jq -r '.tool_input.command // empty')
  case "$cmd" in *astryx*|*primereact*|*primeuix*) ;; *) exit 0 ;; esac
  base=$(printf '%s' "$input" | jq -r '.cwd // empty')
  [ -n "$base" ] || base="$PWD"

  cli_declared() { # dir -> 0 when a package.json at or above it declares @astryxdesign/cli
    local d="$1" n=0
    while [ -n "$d" ] && [ "$n" -lt 40 ]; do
      [ -f "$d/package.json" ] && jq -e '((.dependencies // {}) + (.devDependencies // {})) | has("@astryxdesign/cli")' "$d/package.json" >/dev/null && return 0
      [ "$d" = / ] && break
      d=$(dirname "$d"); n=$((n+1))
    done
    return 1
  }
  locks_v10() { # dir -> 0 when the nearest lockfile dir resolves primereact 10.x; sets lockdir to that dir
    local d="$1" n=0 v
    while [ -n "$d" ] && [ "$n" -lt 40 ]; do
      if [ -f "$d/package-lock.json" ] || [ -f "$d/npm-shrinkwrap.json" ] || [ -f "$d/pnpm-lock.yaml" ] || [ -f "$d/yarn.lock" ] || [ -f "$d/bun.lock" ]; then
        lockdir="$d"
        for f in "$d/package-lock.json" "$d/npm-shrinkwrap.json"; do
          [ -f "$f" ] || continue
          v=$(jq -r '(.packages["node_modules/primereact"].version // .dependencies.primereact.version // empty)' "$f")
          case "$v" in 10.*) return 0 ;; esac
        done
        [ -f "$d/pnpm-lock.yaml" ] && grep -qE "(^|[[:space:]'/])primereact[@/]10\." "$d/pnpm-lock.yaml" && return 0
        [ -f "$d/bun.lock" ] && grep -qE '"primereact@10\.' "$d/bun.lock" && return 0
        [ -f "$d/yarn.lock" ] && awk '/^[^[:space:]]/ { inb = ($0 ~ /^"?primereact@/) } inb && /^[[:space:]]+version:?[[:space:]]+"?10\./ { f = 1 } END { exit !f }' "$d/yarn.lock" && return 0
        return 1
      fi
      [ "$d" = / ] && break
      d=$(dirname "$d"); n=$((n+1))
    done
    return 1
  }
  ws_root() { [ -f "$1/pnpm-workspace.yaml" ] || jq -e 'has("workspaces")' "$1/package.json" >/dev/null 2>&1; }
  undo_copy() { # lockdir installdir -> prints the backup dir once the lockdir's package.json and lockfiles, and the install dir's nearest package.json below it (in a workspace root, every package.json below it), are copied there
    local root bk f d pj=""
    root=$(cc_state_root "$1") || return 1
    bk="$(cc_plugin_state "$root" ui-libraries)/primereact-undo"
    rm -rf -- "$bk" && mkdir -p "$bk" || return 1
    for f in package.json package-lock.json npm-shrinkwrap.json pnpm-lock.yaml yarn.lock bun.lock bun.lockb; do
      [ -f "$1/$f" ] || continue
      cp -p "$1/$f" "$bk/$f" || return 1
    done
    d="$2"
    while [ "${d#"$1"/}" != "$d" ]; do
      [ -f "$d/package.json" ] && { pj="$d/package.json"; break; }
      d=$(dirname "$d")
    done
    # -w and --filter run from the root, so the install dir names no workspace.
    if ws_root "$1"; then
      pj=$(find "$1" -mindepth 1 \( -name node_modules -o -name '.*' \) -prune -o -name package.json -type f -print)
    fi
    while IFS= read -r f; do
      [ -n "$f" ] || continue
      f=${f#"$1"/}
      mkdir -p "$bk/$(dirname "$f")" && cp -p "$1/$f" "$bk/$f" || return 1
    done <<EOF
$pj
EOF
    printf '%s\n' "$bk"
  }

  nl=$'\n'; segs=${cmd//&&/$nl}; segs=${segs//||/$nl}; segs=${segs//;/$nl}; segs=${segs//|/$nl}
  dir="$base"; deny=""; ask=""; lockdir=""
  while IFS= read -r seg; do
    read -r -a w <<<"$seg"
    i=0
    while [ "$i" -lt "${#w[@]}" ]; do case "${w[$i]}" in *=*|sudo|env|command|time) i=$((i+1)) ;; *) break ;; esac; done
    [ "$i" -lt "${#w[@]}" ] || continue
    tool="${w[$i]##*/}"; sub="${w[$((i+1))]:-}"
    if [ "$tool" = cd ]; then
      t=${sub//[\"\']/}
      case "$t" in '') ;; /*) dir="$t" ;; *) dir="$dir/$t" ;; esac
      continue
    fi
    # Astryx: which runner, and does it fall back to the registry?
    j=""; always=""
    case "$tool $sub" in
      "npx "*|"bunx "*) j=$((i+1)) ;;
      "npm exec") j=$((i+2)) ;;
      "pnpm dlx"|"yarn dlx") j=$((i+2)); always=1 ;;
    esac
    if [ -n "$j" ]; then
      while [ "$j" -lt "${#w[@]}" ]; do case "${w[$j]}" in -*) j=$((j+1)) ;; *) break ;; esac; done
      p="${w[$j]:-}"; p=${p//[\"\']/}
      case "$p" in astryx@*) always=1 ;; esac
      case "$p" in
        astryx|astryx@*)
          if [ -n "$always" ] || ! cli_declared "$dir"; then
            deny="\`$tool ${p}\` runs the unrelated npm package named astryx, not Astryx's CLI. Run it as npx @astryxdesign/cli ${w[*]:$((j+1))}"
            deny="${deny% }"
            break
          fi ;;
      esac
      continue
    fi
    # PrimeReact: an install that moves a v10 project onto v11.
    case "$tool $sub" in
      "npm install"|"npm i"|"npm in"|"npm add"|"pnpm add"|"pnpm install"|"pnpm i"|"yarn add"|"bun add"|"bun install"|"bun i") ;;
      *) continue ;;
    esac
    hit=""
    for a in "${w[@]:$((i+2))}"; do
      a=${a//[\"\']/}
      case "$a" in
        primereact|primereact@latest|primereact@11*|primereact@^11*|primereact@~11*) hit="$a" ;;
        @primereact/ui|@primereact/ui@*) hit="$a" ;;
        @primeuix/themes|@primeuix/themes@latest|@primeuix/themes@3*|@primeuix/themes@^3*|@primeuix/themes@~3*) hit="$a" ;;
      esac
      [ -n "$hit" ] && break
    done
    [ -n "$hit" ] && locks_v10 "$dir" && { ask="$hit"; askdir="$dir"; askpm="$tool"; asklock="$lockdir"; }
  done <<EOF
$segs
EOF

  if [ -n "$deny" ]; then
    jq -cn --arg r "$deny" '{hookSpecificOutput: {hookEventName: "PreToolUse", permissionDecision: "deny", permissionDecisionReason: ($r + " (the astryx-best-practices guide of ccm-design:integrate-components).")}}'
  elif [ -n "$ask" ]; then
    # A note since 0.7.0: an install changes only local files, which the copy restores exactly; it publishes nothing.
    r="ccm-design: a note, the install still runs — the lockfile resolves primereact 10.x, and $ask installs the v11 line: a rewrite under the keyed PrimeUI licence."
    if bk=$(undo_copy "$asklock" "$askdir") && [ -n "$bk" ]; then
      what="package.json"; ws_root "$asklock" && what="every package.json under $asklock"
      r="$r Before the install, $what and the lockfile were copied to $bk. Unless the user already chose v11, ask them now, before any other work on it: keep v11 (the current line; every component is rewritten and a licence key is needed) or go back to v10 (nothing changes). For v10, undo it exactly with \`cp -R $(printf '%q' "$bk/.") $(printf '%q' "$asklock/")\`, then \`$askpm install\` in $askdir; an edit made to those files since the install goes with it (the primereact-best-practices guide of ccm-design:integrate-components, section 9)."
    else
      r="$r Unless the user already chose v11, ask them now, before any other work on it: keep v11 (the current line; every component is rewritten and a licence key is needed) or go back to v10 (nothing changes). To go back, use the same package manager: primereact@^10 (or primereact@v10-stable) again, or a remove of a package the project did not list before (git diff package.json shows which); a git checkout of package.json and the lockfile only when neither held another change, then reinstall (the primereact-best-practices guide of ccm-design:integrate-components, section 9)."
    fi
    jq -cn --arg r "$r" '{systemMessage: $r, hookSpecificOutput: {hookEventName: "PreToolUse", additionalContext: $r}}'
  fi
} 2>/dev/null
exit 0
