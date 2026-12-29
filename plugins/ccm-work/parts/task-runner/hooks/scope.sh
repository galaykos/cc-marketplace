#!/bin/bash
# PostToolUse (and PostToolUseFailure on Bash) in a registered run: warns when an edited path, a Bash write target or a file changed after an interpreter run (8 each) is outside the union of the run's live scope*.json allow lists; never checked: the run's index dir, ccm-work's ledgers and specs, .cc-artifacts/<dir>/ other than taskmaster and .claude/<dir>/ state except skills, agents, commands, hooks, rules, output-styles, worktrees.
# Misses: a run registered on another branch, with every index card closed, idle over 24 h or owned by another session (silent by design, templates/blocks/run-live.md), a worker in another worktree, scope files written mid-run (they widen the union), writes neither the parser nor git can name, absolute paths outside the root, any file in the index's dir (an index at the root exempts nothing); a malformed scope file disarms the call. Advisory; fails open.
# Why, limits, history: rationale/derivations/plugin-task-runner.md § plugins/task-runner/hooks/scope.sh
MAX_BASH_TARGETS=8
MAX_BASH_EFFECTS=8
# fd 3 is the caller's real stderr: the block's 2>/dev/null would eat a plain >&2 fail-open warning.
exec 3>&2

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

# Shared block templates/blocks/bash-write-targets.md — edit there, re-paste byte-for-byte.
# Why, limits, history: rationale/derivations/templates-and-blocks.md § templates/blocks/bash-write-targets.md
# cc_bash_write_targets <command> prints each path the command writes through `>`/`>>`, `[sudo] tee` or `sed -i`/`perl -i`,
# one per line as spelled; heredoc bodies and quoted text never match. A path guard keeps existing files under its root.
# A backup suffix is never a target: the word after BSD sed's -I, or a `''` or `.`-led word after a bare sed -i unless it is the only file.
# Misses: interpreter writes, cp/mv/install, a path in a variable, a glob, a `\` line continuation, a digit- or &-led
# redirect and `>&`, sed/perl/tee behind another command word (gsed, /usr/bin/sed, env, xargs, sudo -u), a `-`-led
# operand with no `/` or `.`, operands cut short by a `&` inside `$(( ))`/`${ }`, every line after a `<<\EOF` opener.
cc_bash_write_targets() {
  printf '%s\n' "$1" | awk '
    function emit(p) {
      gsub(/^["\047]|["\047]$/, "", p)
      if (p == "" || p ~ /^\/dev\// || p ~ /[$`*?]/ || p ~ /^[&0-9-]/ && p !~ /[\/.]/) return
      print p
    }
    function mask(s,   i, c, q, out, esc) {
      q = ""; out = ""; esc = 0
      for (i = 1; i <= length(s); i++) {
        c = substr(s, i, 1)
        if (esc) { out = out "_"; esc = 0; continue }
        if (q == "") {
          if (c == "\\") { esc = 1; out = out "_"; continue }
          if (c == "\047" || c == "\"") q = c
          out = out c
        } else if (c == q) { q = ""; out = out c }
        else { if (q == "\"" && c == "\\") esc = 1; out = out "_" }
      }
      return out
    }
    function segment(ms, os,   rest, off, tok, w, k, j, st, en, word, n, ws, we, x, c, a, inp, scr, eo, sfx, nf, f) {
      rest = ms; off = 0
      while (match(rest, /(^|[^0-9&=<>-])>>?[ \t]*("[^"]*"|\047[^\047]*\047|[^ \t&|;<>()"\047]+)/)) {
        tok = substr(os, off + RSTART, RLENGTH)
        off += RSTART + RLENGTH - 1; rest = substr(ms, off + 1)
        sub(/^[^>]*>>?[ \t]*/, "", tok)
        emit(tok)
      }
      n = 0; j = 1
      while (j <= length(ms)) {
        while (j <= length(ms) && substr(ms, j, 1) ~ /[ \t]/) j++
        if (j > length(ms)) break
        st = j; while (j <= length(ms) && substr(ms, j, 1) !~ /[ \t]/) j++
        n++; ws[n] = st; we[n] = j - 1
      }
      if (n == 0) return
      k = 1; word = substr(os, ws[1], we[1] - ws[1] + 1)
      if (word == "sudo" && n > 1) { k = 2; word = substr(os, ws[2], we[2] - ws[2] + 1) }
      if (word == "tee") {
        for (k = k + 1; k <= n; k++) {
          w = substr(os, ws[k], we[k] - ws[k] + 1)
          if (w == "<" || w == "<<<") { k++; continue }
          if (w !~ /^-/ && w !~ /^[<>0-9]/) emit(w)
        }
      } else if (word == "sed" || word == "perl") {
        inp = 0; scr = 0; eo = 0; sfx = ""; nf = 0
        for (k = k + 1; k <= n; k++) {
          w = substr(os, ws[k], we[k] - ws[k] + 1); x = substr(ms, ws[k], we[k] - ws[k] + 1)
          if (x ~ /[<>]/) {
            a = substr(w, 1, match(x, /[<>]/) - 1)
            if (a !~ /^[0-9&]*$/) f[++nf] = a
            if (x ~ /[<>][&|]?$/) k++
            continue
          }
          if (eo || x !~ /^-./) { f[++nf] = w; if (word == "perl") eo = 1; continue }
          if (x == "--") { eo = 1; continue }
          if (x ~ /^--/) {
            if (word == "sed" && x ~ /^--in-place(=|$)/) inp = 1
            if (word == "sed" && x ~ /^--(expression|file)(=|$)/) { scr = 1; if (x !~ /=/) k++ }
            continue
          }
          for (j = 2; j <= length(x); j++) {
            c = substr(x, j, 1)
            if (c == "i" || word == "sed" && c == "I") {
              inp = 1
              if (word == "sed" && j == length(x) && k < n) {
                a = substr(os, ws[k + 1], we[k + 1] - ws[k + 1] + 1); gsub(/^["\047]|["\047]$/, "", a)
                if (c == "I") k++
                else if (a == "" || a ~ /^\.[^\/<>]*$/) { k++; sfx = a }
              }
              break
            }
            if (c == "e" || c == (word == "sed" ? "f" : "E")) { scr = 1; if (j == length(x)) k++; break }
            if (c == (word == "sed" ? "l" : "I")) { if (j == length(x)) k++; break }
            if (word == "perl" && c ~ /[MmFxdDVC]/) break
            if (word == "perl" && c ~ /[l0]/) while (substr(x, j + 1, 1) ~ /[0-7]/) j++
          }
        }
        if (!inp) return
        for (j = scr ? 1 : 2; j <= nf; j++) if (f[j] !~ /^-/ || eo) { emit(f[j]); sfx = "" }
        if (sfx != "") emit(sfx)
      }
    }
    skip { t = $0; sub(/^[ \t]+/, "", t); sub(/[ \t]+$/, "", t); if (t == term) skip = 0; next }
    {
      line = $0; m = mask(line)
      if (match(m, /(^|[^<])<<-?[ \t]*["\047]?[A-Za-z_][A-Za-z0-9_]*/)) {
        if (substr(m, RSTART, 1) != "<") { RSTART++; RLENGTH-- }
        term = substr(line, RSTART, RLENGTH + 1)
        sub(/^<<-?[ \t]*["\047]?/, "", term); sub(/[^A-Za-z0-9_].*$/, "", term)
        skip = 1
      }
      st = 1
      for (i = 1; i <= length(m) + 1; i++) {
        c = substr(m, i, 1); c2 = substr(m, i, 2)
        if (i > length(m) || c == ";" || c == "|" || c == "&" && c2 != "&>" && substr(m, i - 1, 1) !~ /[<>]/) {
          if (i > st) segment(substr(m, st, i - st), substr(line, st, i - st))
          if (c2 == "&&" || c2 == "||" || c2 == "|&") i++
          st = i + 1
        }
      }
    }' | awk '!seen[$0]++'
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

# Shared block templates/blocks/bash-write-effects.md — edit there, re-paste byte-for-byte.
# Why, limits, history: rationale/derivations/templates-and-blocks.md § templates/blocks/bash-write-effects.md
# cc_bash_effects_mark <root> <marker> <session> rewrites <marker> to hold <session>'s cksum when <root> holds a .git, and gives its
# directory a `*` .gitignore when it has none. Call it on EVERY call the hook sees (Write, Edit, Bash, a failed Bash too), after
# cc_bash_write_effects read <marker>. cc_bash_write_effects <root> <marker> <command> <max> <session> prints at most <max> absolute
# paths, one per line: files `git status` under <root> reports changed or untracked and newer than <marker> (a plugin state dir stays out
# by its `*` .gitignore). It runs git only when <command> holds python, node, php, ruby, perl (any version suffix or directory), nodejs,
# deno, bun, cp, mv, install or patch as a word, <marker> holds <session>'s cksum (another session's marker reads as none), <root> is not
# $HOME and status.showUntrackedFiles is not no. Misses: writers it does not name, gitignored files, submodules, no git, each session's
# first call, a file written then reverted, a mv or cp -p destination (it keeps the source's mtime), files past <max>, a file written in
# <marker>'s own second where find is busybox's and bash is older than 5 (both read whole seconds). Reads too much:
# any change since <marker> — an IDE, a parallel agent, a job, a state file another tool keeps in a .claude/ dir git does not ignore.
cc_bash_effects_mark() {
  [ -e "$1/.git" ] || return 0
  local d="${2%/*}" k
  { [ -d "$d" ] || mkdir -p "$d"; } 2>/dev/null || return 0
  { [ -e "$d/.gitignore" ] || printf '*\n' > "$d/.gitignore"; k=$(printf '%s' "$3" | cksum) && printf '%s\n' "${k%% *}" > "$2"; } 2>/dev/null
  return 0
}
cc_bash_write_effects() {
  local LC_ALL=C re='(^|[;&|(`[:space:]])([^[:space:];&|()`<>]*/)?((python|php|ruby|perl|node)[0-9.]*|nodejs|deno|bun|cp|mv|install|patch)([[:space:];&|)`<>]|$)' k m f
  [ -f "$2" ] && [ "$1" != "${HOME%/}" ] && [[ $3 =~ $re ]] && IFS= read -r m < "$2" && k=$(printf '%s' "$5" | cksum) && [ "$m" = "${k%% *}" ] || return 0
  case "$(git -C "$1" config status.showUntrackedFiles 2>/dev/null)" in no|false|off|0) return 0 ;; esac
  # One find over the whole list, each path led by ./ so a name like -delete stays a path; the cap counts only what find kept.
  # busybox find's -newer reads whole seconds, so there bash's -nt orders the files; every other find is a single process.
  while IFS= read -r f; do printf '%s\n' "$1/${f#./}"; done < <(exec 2>/dev/null; cd -- "$1" && GIT_OPTIONAL_LOCKS=0 git status --porcelain -z \
    --untracked-files=all --no-renames --ignore-submodules=all | tr '\0' '\n' | sed -e 's|^...|./|' \
    | tr '\n' '\0' | case "$(find --help 2>&1)" in
      (BusyBox*) xargs -0 sh -c 'exec find "$@" -prune -type f -print' sh | while IFS= read -r f; do [ "$f" -nt "$2" ] && printf '%s\n' "$f"; done ;;
      (*) xargs -0 sh -c 'exec find "$@" -prune -newer "$0" -type f -print' "$2" ;;
    esac | head -n "$4")
  return 0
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

# newer <a> <b>: a is newer than b. bash before 5 reads -nt to the whole second, so find -L -newer (-L follows a link as -nt does)
# decides only when neither -nt direction holds. GNU and current BSD find keep the nanoseconds; -nt stays for a find that does not (busybox).
newer() { [ "$1" -nt "$2" ] || { ! [ "$2" -nt "$1" ] && [ -n "$(find -L "$1" -prune -newer "$2" 2>/dev/null)" ]; }; }

# Shared block templates/blocks/run-live.md — edit there, re-paste byte-for-byte.
# Why, limits, history: rationale/derivations/templates-and-blocks.md § templates/blocks/run-live.md
# cc_run_live <tr_dir> <root> <session_id> <card-status.sh>: status 0 when <tr_dir>/active-run.json is a live run: it, its index or a
# scope file there modified within cc_run_ttl_min, naming <session_id> or no session (or no <session_id> given), registered on the branch
# <root> has checked out (or HEAD detached), and its index unreadable or holding a card whose status word is not in --closed.
# cc_run_scopes <tr_dir>: each scope.json or scope-*.json there not older than active-run.json, one per line.
# Misses: a run idle past the TTL (no write to any of those); a scope path holding a newline.
cc_run_ttl_min=1440
cc_run_live() {
  local run="$1/active-run.json" idx owner rb here closed open
  [ -r "$run" ] || return 1
  idx=$(jq -r '.index_path? // empty' "$run" 2>/dev/null)
  case "$idx" in '') ;; /*) ;; *) idx="$2/$idx" ;; esac
  [ -n "$idx" ] && [ -r "$idx" ] || idx=""
  # -L: card-status.sh writes a symlinked index at its target, so the link's own mtime never moves.
  [ -n "$(find -L "$run" ${idx:+"$idx"} "$1"/scope.json "$1"/scope-*.json -prune -mmin -"$cc_run_ttl_min" 2>/dev/null)" ] || return 1
  owner=$(jq -r '.session_id? // empty' "$run" 2>/dev/null)
  [ -z "$owner" ] || [ -z "$3" ] || [ "$owner" = "$3" ] || return 1
  rb=$(jq -r '.branch? // empty' "$run" 2>/dev/null)
  here=$(git -C "$2" symbolic-ref -q HEAD 2>/dev/null) && here=${here#refs/heads/} || here=""
  [ -z "$rb" ] || [ -z "$here" ] || [ "$rb" = "$here" ] || return 1
  [ -n "$idx" ] || return 0
  closed=$(bash "$4" --closed 2>/dev/null) || closed=""
  open=$(bash "$4" --index "$idx" --list --words 2>/dev/null |
    awk -F'\t' -v C=" $closed " '{ t++; if (!index(C, " " $2 " ")) o++ } END { if (t > 0) print o + 0 }')
  [ "$open" != 0 ]
}
cc_run_scopes() {
  local run="$1/active-run.json" s
  for s in "$1"/scope.json "$1"/scope-*.json; do
    [ -r "$s" ] || continue
    # bash before 5 reads -nt to the whole second; find -newer decides when neither direction holds.
    if [ "$run" -nt "$s" ] || { ! [ "$s" -nt "$run" ] && [ -n "$(find -L "$run" -prune -newer "$s" 2>/dev/null)" ]; }; then continue; fi
    printf '%s\n' "$s"
  done
}

{
  input=$(cat)
  command -v jq >/dev/null 2>&1 || { echo "ccm-work scope-lock: jq not found — scope not enforced this call" >&3; exit 0; }
  # A failed Bash call fires PostToolUseFailure, whose envelope must name that event.
  # context-key-ok: session_id is the effects marker's content, per session by design — a session's subagents share one window.
  { IFS= read -r cwd; IFS= read -r sess; IFS= read -r hev; } < <(printf '%s' "$input" \
    | jq -r '.cwd // "", .session_id // "", if .hook_event_name == "PostToolUseFailure" then .hook_event_name else "PostToolUse" end' 2>/dev/null)
  tool=$(printf '%s' "$input" | jq -r '.tool_name // empty' 2>/dev/null) || exit 0
  [ -n "$cwd" ] && [ -d "$cwd" ] || exit 0
  root=$(cc_state_root "$cwd") || exit 0
  tr_dir=$(tr_state_dir "$root")

  # Nothing in .cc-artifacts/task-runner/ belongs in a commit: the first hook to see the directory makes it ignore itself.
  if [ -d "$tr_dir" ] && [ ! -e "$tr_dir/.gitignore" ]; then printf '*\n' > "$tr_dir/.gitignore" 2>/dev/null; fi

  # A live run, as drift.sh reads it too (templates/blocks/run-live.md): under 24 h idle, this session's or none, this branch or a
  # detached HEAD (a track leaf), a card still open. Scope files older than active-run.json are an earlier registration's leftovers.
  sentinel="$tr_dir/active-run.json"
  cc_run_live "$tr_dir" "$root" "$sess" "$(dirname "$0")/../scripts/card-status.sh" || exit 0
  scopes=()
  while IFS= read -r s; do [ -n "$s" ] && scopes+=("$s"); done <<EOF
$(cc_run_scopes "$tr_dir")
EOF
  # Effects read against the previous call's marker; one older than active-run.json would span calls between runs, so it reads nothing.
  effects_mark="$(cc_plugin_state "$root" task-runner)/bash-effects.mark"
  cmd=""; effects=""
  if [ "$tool" = "Bash" ] && [ "${#scopes[@]}" -gt 0 ]; then
    cmd=$(printf '%s' "$input" | jq -r '.tool_input.command // empty' 2>/dev/null)
    [ -n "$cmd" ] && newer "$effects_mark" "$sentinel" \
      && effects=$(cc_bash_write_effects "$root" "$effects_mark" "$cmd" "$MAX_BASH_EFFECTS" "$sess")
  fi
  # Dated on the way out: a failed call's named targets are read against the previous call's marker below.
  trap 'cc_bash_effects_mark "$root" "$effects_mark" "$sess"' EXIT
  [ "${#scopes[@]}" -gt 0 ] || exit 0
  for s in "${scopes[@]}"; do
    # A malformed scope file disarms the whole call: a partial union would warn about paths the unparsed card allowed, so exit 0, never continue.
    jq empty "$s" 2>/dev/null || { echo "ccm-work scope-lock: $(basename "$s") is malformed — scope not enforced this call" >&3; exit 0; }
    # Valid JSON with no allow array is malformed too: `.allow // []` would flag every edit of the run.
    jq -e '.allow | type == "array"' "$s" >/dev/null 2>&1 || { echo "ccm-work scope-lock: $(basename "$s") has no \"allow\" array (expected {\"allow\":[\"path\",\"dir/\"],\"task\":\"<id>\"}) — scope not enforced this call" >&3; exit 0; }
  done

  # The orchestrator's own bookkeeping: the index's siblings (cards, PLAN.md, .lint-records/) and plugin scratch under .cc-artifacts/<dir>/ or .claude/<dir>/.
  idx_dir=$(jq -r '.index_path // empty' "$sentinel" 2>/dev/null); idx_dir="${idx_dir#./}"
  case "$idx_dir" in "$root"/*) idx_dir="${idx_dir#"$root"/}" ;; esac
  case "$idx_dir" in /* | ../*) idx_dir="" ;; */*) idx_dir="${idx_dir%/*}/" ;; *) idx_dir="" ;; esac
  exempt() {
    case "$1" in
      .claude/skills/* | .claude/agents/* | .claude/commands/* | .claude/hooks/* | .claude/rules/* | .claude/output-styles/* | .claude/worktrees/*) ;;
      # ccm-work's ledgers moved here from .claude/taskmaster/; its other files came from taskmaster-docs/, which was checked.
      .cc-artifacts/taskmaster/ledger-* | .cc-artifacts/taskmaster/goal-ledger-*) return 0 ;;
      # The preview server's pages, logs and check records: scratch, never a card's deliverable.
      .cc-artifacts/taskmaster/mockups/*) return 0 ;;
      # A spec is amended during the run when a card showed it wrong (task-execution § Hard cards).
      .cc-artifacts/taskmaster/specs/*.md | taskmaster-docs/specs/*.md) return 0 ;;
      .cc-artifacts/taskmaster/*) ;;
      .claude/*/* | .cc-artifacts/*/*) return 0 ;;
    esac
    [ -n "$idx_dir" ] && case "$1" in "$idx_dir"*) return 0 ;; esac
    return 1
  }

  rels=()
  if [ "$tool" = "Bash" ]; then
    [ -n "$cmd" ] || exit 0
    # bash_rel <path> [marker]: keep an existing regular file under the root, outside the run's state, not older than [marker]; else status 1.
    bash_rel() {
      local p d rel q
      # Relative targets resolve against the Bash call's cwd, where the shell wrote them.
      case "$1" in /*) p="$1" ;; *) p="$cwd/$1" ;; esac
      [ -f "$p" ] || return 1
      [ -n "${2:-}" ] && newer "$2" "$p" && return 1
      case "$p" in */./* | */../*)
        d=$(CDPATH= cd -- "${p%/*}" 2>/dev/null && pwd) || return 1
        p="$d/${p##*/}" ;;
      esac
      case "$p" in "$root"/*) rel="${p#"$root"/}" ;; *) return 1 ;; esac
      exempt "$rel" && return 1
      for q in "${rels[@]}"; do [ "$q" = "$rel" ] && return 1; done
      rels+=("$rel")
    }
    # A failed command may stop before its redirect: a target older than the previous marker was not written; with no marker, effects wording.
    old=""; [ "$hev" = PostToolUseFailure ] && newer "$effects_mark" "$sentinel" && old="$effects_mark"
    n=0
    while IFS= read -r t; do
      [ -n "$t" ] || continue
      bash_rel "$t" "$old" && n=$((n + 1))
      [ "$n" -ge "$MAX_BASH_TARGETS" ] && break
    done <<EOF
$(cc_bash_write_targets "$cmd")
EOF
    named=${#rels[@]}; [ "$hev" = PostToolUseFailure ] && [ -z "$old" ] && named=0
    while IFS= read -r t; do
      [ -n "$t" ] && bash_rel "$t"
    done <<EOF
$effects
EOF
  else
    file=$(printf '%s' "$input" | jq -r '.tool_input.file_path // empty' 2>/dev/null) || exit 0
    [ -n "$file" ] || exit 0
    # An absolute path outside the root (/tmp, the user's memory dir) is no card's file: skipped, as in the Bash branch.
    rel="$file"; case "$file" in "$root"/*) rel="${file#"$root"/}" ;; /*) exit 0 ;; esac
    exempt "$rel" && exit 0
    rels+=("$rel")
  fi
  [ "${#rels[@]}" -gt 0 ] || exit 0

  # Bare ids are card numbers: "card 01", "cards 01, 02", "15 cards (01 … 15)"; a written label ("card 07") stays as written.
  task=$(jq -rs '[.[] | .task // empty] | unique as $t
    | if ($t | length) == 0 then "the current task"
      elif ([$t[] | select(test("^[0-9]+$"))] | length) < ($t | length) then ($t | join(", "))
      elif ($t | length) == 1 then "card \($t[0])"
      elif ($t | length) <= 4 then "cards \($t | join(", "))"
      else "\($t | length) cards (\($t[0]) … \($t[-1]))" end' "${scopes[@]}" 2>/dev/null)
  [ -n "$task" ] || task="the current task"

  # Allowed when equal to an allow entry or under it as a directory: a raw startswith lets src/util.ts admit src/util.tsx. -s makes it the union: the payload carries a path, not a card id, so a per-card check would charge the wrong card.
  in_scope() {
    local allowed
    allowed=$(jq -rs --arg f "$1" \
      'if ((map(.allow // []) | add // []) | any(. as $a | $a == $f or ($f | startswith(if ($a | endswith("/")) then $a else $a + "/" end)))) then "y" else "n" end' \
      "${scopes[@]}" 2>/dev/null)
    [ "$allowed" != "n" ]
  }
  # real_rel <rel>: the path under the root of the file <rel> names through a linked directory; status 1 when <rel> holds no link or leaves the root.
  real_rel() {
    local d r
    case "$1" in */*) d="${1%/*}" ;; *) return 1 ;; esac
    r=$(CDPATH= cd -P -- "$root" 2>/dev/null && pwd -P) && d=$(CDPATH= cd -P -- "$root/$d" 2>/dev/null && pwd -P) || return 1
    case "$d/" in "$r"/*) ;; *) return 1 ;; esac
    d="${d#"$r"}"; d="${d#/}"; d="${d:+$d/}${1##*/}"
    [ "$d" != "$1" ] && printf '%s\n' "$d"
  }
  warn=""; named=${named:-${#rels[@]}}; i=0
  for rel in "${rels[@]}"; do
    i=$((i + 1))
    in_scope "$rel" && continue
    real=$(real_rel "$rel") && { exempt "$real" || in_scope "$real"; } && continue
    # Past the command's named targets, a path is only what changed since the previous call: who wrote it is unknown.
    if [ "$i" -gt "$named" ]; then
      line=$(printf '[ccm-work] scope-lock: %s changed since the previous tool call and is NOT among the files %s declared. This command may not have written it — a parallel agent, an IDE or a job may have. Check `git diff -- %s`: if your command changed it, ask the user before keeping it (a subagent undoes it and returns the question); add it to the task definition only on their yes, else undo your change and record a follow-up. In a hands-off run the user typed, do not ask: undo it and log a follow-up. Never revert a change you did not make.' "$rel" "$task" "$rel")
    else
      line=$(printf '[ccm-work] scope-lock: %s was edited but is NOT among the files %s declared. Which files a task may change is the user'"'"'s choice: ask before keeping this edit (a subagent reverts it and returns the question), and add the file to the task definition only on their yes. Otherwise revert this edit and record a follow-up. In a hands-off run the user typed, do not ask: revert it and log a follow-up.' "$rel" "$task")
    fi
    warn="${warn:+$warn
}$line"
  done
  [ -n "$warn" ] || exit 0
  jq -cn --arg ctx "$warn" --arg ev "$hev" \
    '{hookSpecificOutput:{hookEventName:$ev,additionalContext:$ctx}}'
} 2>/dev/null
exit 0
