#!/bin/bash
# PostToolUse (PostToolUseFailure on Bash): matches the edited file, each existing file a Bash command wrote under the root (named, or changed in git after an interpreter, cp, mv, install or patch run), and the command itself against rules.tsv; prints at most NUDGE_CAP plugin:skill nudges, none already loaded or already in the transcript.
# Silent on targets outside the root, under taskmaster-docs/, .claude/ or .cc-artifacts/ (not its design-kit/), git-ignored, or an image, audio, 3D, Unity, .csv/.tsv or .lock file. Misses a CLI run through a script or npm alias, Bash targets or changed files past the eighth. Fails open. Off: CC_REMIND=off (or /config cc_remind); CC_ROUTE silences route-prompt.sh, not this.
# Why, limits, history: rationale/derivations/plugin-skill-router.md § plugins/skill-router/hooks/route.sh
MAX_BASH_TARGETS=8
MAX_BASH_EFFECTS=8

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

# Shared block templates/blocks/option-resolver.md — edit there, re-paste byte-for-byte.
# Why, limits, history: rationale/derivations/templates-and-blocks.md § templates/blocks/option-resolver.md
# cc_option <ENV_NAME> <default> [<level-file>] prints, status 0, the first non-empty of: variable ENV_NAME,
# <level-file>'s first word, option CLAUDE_PLUGIN_OPTION_<ENV_NAME> (true/false as on/off), <default>.
# With <default> on (an on/off switch) false, 0, no or off in any case, spaces around it dropped, prints off; any other <default> (a level, a number) changes nothing.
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
  if [ "${2:-}" = on ]; then
    opt="${v#"${v%%[![:space:]]*}"}"; opt="${opt%"${opt##*[![:space:]]}"}"
    case "$opt" in [Ff][Aa][Ll][Ss][Ee] | 0 | [Nn][Oo] | [Oo][Ff][Ff]) v=off ;; esac
  fi
  printf '%s\n' "$v"
  return 0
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
# route_cmd_mask <command> prints the command as command rows see it: quoted text as `_`, heredoc bodies blank, `$(…)` live.
route_cmd_mask() {
  printf '%s\n' "$1" | awk '
    BEGIN { st = "U"; nq = 0; qh = 1 }
    qh <= nq {
      t = $0; sub(/^[ \t]+/, "", t); sub(/[ \t]+$/, "", t)
      if (t == hq[qh]) qh++
      print ""; next
    }
    {
      line = $0; out = ""; n = length(line)
      for (i = 1; i <= n; i++) {
        c = substr(line, i, 1); two = substr(line, i, 2); top = substr(st, length(st), 1)
        if (top == "S") {
          if (c == "\047") { st = substr(st, 1, length(st) - 1); out = out c } else out = out "_"
          continue
        }
        if (top == "D") {
          if (c == "\\") { out = out "__"; i++ }
          else if (c == "\"") { st = substr(st, 1, length(st) - 1); out = out c }
          else if (two == "$(") { st = st "C"; out = out two; i++ }
          else out = out "_"
          continue
        }
        if (c == "\\") { out = out "__"; i++; continue }
        if (c == "\047") { st = st "S"; out = out c; continue }
        if (c == "\"") { st = st "D"; out = out c; continue }
        if (top == "C" && c == ")") { st = substr(st, 1, length(st) - 1); out = out c; continue }
        if (two == "$(") { st = st "C"; out = out two; i++; continue }
        if (substr(line, i, 3) == "<<<") { out = out "<<<"; i += 2; continue }
        if (two == "<<" && match(substr(line, i + 2), /^-?[ \t]*["\047\\]?[A-Za-z_][A-Za-z0-9_]*["\047]?/)) {
          w = substr(line, i + 2, RLENGTH); sub(/^-?[ \t]*["\047\\]?/, "", w); sub(/["\047]$/, "", w)
          hq[++nq] = w; out = out substr(line, i, RLENGTH + 2); i += RLENGTH + 1; continue
        }
        out = out c
      }
      print out
    }'
}
{
  input=$(cat)
  command -v jq >/dev/null 2>&1 || exit 0

  case "$(cc_option CC_REMIND on)" in off) exit 0 ;; esac

  tool=$(printf '%s' "$input" | jq -r '.tool_name // empty' 2>/dev/null) || exit 0
  rules="${CLAUDE_PLUGIN_ROOT}/rules.tsv"
  [ -f "$rules" ] || exit 0
  # A failed Bash call fires PostToolUseFailure, whose envelope must name that event.
  { IFS= read -r cwd; IFS= read -r sess; IFS= read -r hev; IFS= read -r aid; } < <(printf '%s' "$input" \
    | jq -r '.cwd // "", .session_id // "", if .hook_event_name == "PostToolUseFailure" then .hook_event_name else "PostToolUse" end, .agent_id // ""' 2>/dev/null)
  [ -n "$cwd" ] && [ -d "$cwd" ] || exit 0
  root=$(cc_state_root "$cwd") || exit 0
  state_dir=$(cc_plugin_state "$root" skill-router)
  effects_mark="$state_dir/bash-effects.mark"
  bash_targets=""; bash_effects=""; cmd_hits=""
  if [ "$tool" = Bash ]; then
    bash_cmd=$(printf '%s' "$input" | jq -r '.tool_input.command // empty' 2>/dev/null) || exit 0
    [ -n "$bash_cmd" ] || exit 0
    # Every shape cc_bash_write_targets returns holds one of these words, so a miss skips its awk safely.
    case "$bash_cmd" in
      *'>'*|*tee*|*sed*|*perl*) bash_targets=$(cc_bash_write_targets "$bash_cmd" | head -n "$MAX_BASH_TARGETS") ;;
    esac
    cmd_masked=""; masked=0
    while IFS=$'\t' read -r stype pattern skill plugin conf marker || [ -n "$stype" ]; do
      [ "${conf%$'\r'}" = high ] || continue
      printf '%s' "$bash_cmd" | grep -qE "$pattern" 2>/dev/null || continue
      [ "$masked" = 1 ] || { cmd_masked=$(route_cmd_mask "$bash_cmd"); masked=1; }
      m=$(printf '%s' "$cmd_masked" | grep -m1 -oE "$pattern" 2>/dev/null) || continue
      # An empty marker is spelled `-`: a tab-IFS `read` collapses an empty field and would shift the matched text into it.
      m="${m%%$'\n'*}"; marker="${marker%$'\r'}"; [ -n "$marker" ] || marker=-
      cmd_hits="${cmd_hits}${skill}"$'\t'"${plugin}"$'\t'"${marker}"$'\t'"${m}"$'\n'
    done < <(grep "^command"$'\t' "$rules" 2>/dev/null)
    bash_effects=$(cc_bash_write_effects "$root" "$effects_mark" "$bash_cmd" "$MAX_BASH_EFFECTS" "$sess")
  fi
  # Every call dates the marker, an Edit or a no-write command too, so a run's effects are only what changed since the previous call; PostToolUse runs after the tool, so dating here equals dating at exit.
  cc_bash_effects_mark "$root" "$effects_mark" "$sess"
  # hooks.json's unanchored matcher admits any MCP tool named with Edit, Write or Bash; only create_new_file names a file it wrote.
  case "$tool" in *create_new_file) ;; mcp__*) exit 0 ;; esac
  [ "$tool" != Bash ] || [ -n "$bash_targets" ] || [ -n "$bash_effects" ] || [ -n "$cmd_hits" ] || exit 0

  # The host sends the main transcript in a subagent's payload too (hooks docs § SubagentStop), so this keys one state file per session and root.
  session_id=$(printf '%s' "$input" | jq -r '.transcript_path // .session_id // empty' 2>/dev/null) || exit 0
  file_path=""
  if [ "$tool" != Bash ]; then
    # pathInProject: the JetBrains MCP create_new_file key.
    file_path=$(printf '%s' "$input" | jq -r '.tool_input.file_path // .tool_input.pathInProject // empty' 2>/dev/null) || exit 0
    [ -n "$file_path" ] || exit 0
  fi
  [ -n "$session_id" ] || exit 0

  # route_ext <path> asset — status 0 when <path> ends, in any case, in an `asset` extension (no rules.tsv row names one).
  route_ext() {
    local rc=1 was_off=1
    shopt -q nocasematch && was_off=0
    shopt -s nocasematch
    case "$2:$1" in
      asset:*.png|asset:*.jpg|asset:*.jpeg|asset:*.gif|asset:*.webp|asset:*.svg|asset:*.blend|asset:*.fbx|asset:*.glb|asset:*.gltf) rc=0 ;;
      asset:*.meta|asset:*.mat|asset:*.controller|asset:*.anim|asset:*.wav|asset:*.mp3|asset:*.ogg|asset:*.csv|asset:*.tsv|asset:*.lock) rc=0 ;;
    esac
    [ "$was_off" -eq 1 ] && shopt -u nocasematch
    return "$rc"
  }

  # route_target_ok <path> — a file worth a rubric: under the project root, outside taskmaster-docs/, .claude/ and .cc-artifacts/, not an asset, not ignored by git.
  # .cc-artifacts/design-kit/ stays routable: rules.tsv's design-kit rows key on it, as they did on .design-kit/ and design-system/.
  route_target_ok() {
    case "$1" in "$root"/*) ;; *) return 1 ;; esac
    case "/${1#"$root"/}" in */.cc-artifacts/design-kit/*) ;; */taskmaster-docs/*|*/.claude/*|*/.cc-artifacts/*) return 1 ;; esac
    route_ext "$1" asset && return 1
    ! git -C "$root" check-ignore -q -- "$1" 2>/dev/null
  }

  # Two parallel arrays per target: rec, the spelling a nudge names; abs, the file on disk.
  rec=(); abs=()
  if [ "$tool" = Bash ]; then
    while IFS= read -r t; do
      [ -n "$t" ] || continue
      case "$t" in /*) p="$t" ;; *) p="$cwd/$t" ;; esac
      pd="${p%/*}"; [ -n "$pd" ] || pd=/
      pd=$(CDPATH= cd -- "$pd" 2>/dev/null && pwd) || continue
      p="${pd%/}/${p##*/}"
      [ -f "$p" ] || continue
      route_target_ok "$p" || continue
      for q in "${abs[@]}"; do [ "$q" = "$p" ] && continue 2; done
      rec+=("$p"); abs+=("$p")
    done <<EOF_TARGETS
$bash_targets
$bash_effects
EOF_TARGETS
    [ "${#abs[@]}" -gt 0 ] || [ -n "$cmd_hits" ] || exit 0
  else
    p="$cwd/$file_path"
    case "$file_path" in /*) p="$file_path" ;; esac
    # Resolved only to test the root prefix (`../`); a directory that does not exist keeps the spelling it was given.
    pd=$(CDPATH= cd -- "${p%/*}" 2>/dev/null && pwd) && pt="${pd%/}/${p##*/}" || pt="$p"
    route_target_ok "$pt" || exit 0
    rec+=("$file_path"); abs+=("$p")
  fi

  PLUGINS_DIR=""; PLUGIN_LAYOUT="flat"
  . "$(dirname "$0")/plugins-dir.sh" 2>/dev/null
  command -v pr_resolve_plugins_dir >/dev/null 2>&1 && pr_resolve_plugins_dir

  # Hashed: the context key is usually an absolute path, and a raw one names a file whose parent directories never exist.
  ctx=$(printf '%s' "$session_id" | cksum 2>/dev/null | cut -d' ' -f1)
  [ -n "$ctx" ] || exit 0
  state_file="$state_dir/fired-$ctx.json"
  fired=""
  # `loaded` (skills the transcript showed loaded before any nudge) and `seen` (nudged under another root's state) are skipped like `fired` but kept apart: the SessionEnd ledger reports `fired` as surfaced here.
  [ -r "$state_file" ] && fired=$(jq -r '((.fired // []) + (.loaded // []) + (.seen // []))[]' "$state_file" 2>/dev/null)

  # set_target <i> — the globals every matcher below reads, for target i.
  set_target() {
    file_path="${rec[$1]}"; target="${abs[$1]}"
    base=$(basename "$file_path")
    rel="$file_path"
    case "$target" in "$root"/*) rel="${target#"$root"/}" ;; esac
  }

  # Any file but prose: a `content` row fires on it (nudge_high_matches). A NOTES.md naming gsap is not a three.js scene.
  inline_ext() {
    case "$(printf '%s' "$base" | tr 'A-Z' 'a-z')" in
      *.md|*.mdx|*.markdown|*.txt|*.rst|*.adoc|*.asciidoc|*.json) return 1 ;;
    esac
    return 0
  }

  plugin_installed() { # $1 owning_plugin — fire-if-uncertain
    command -v pr_plugin_installed >/dev/null 2>&1 || return 0
    pr_plugin_installed "$1"
  }
  already_fired() { printf '%s\n' "$fired" | grep -qxF "$1"; }

  match_glob() { # $1 pattern
    # Case-insensitive: scaffolders ship one framework directory as both `Pages` and `pages`.
    local pat="$1" rc=1 nocase_was_off=1
    shopt -q nocasematch && nocase_was_off=0
    shopt -s nocasematch
    case "$pat" in
      '**/'*'/**')
        local mid="${pat#**/}"; mid="${mid%/**}"
        case "/$rel" in *"/$mid/"*) rc=0 ;; esac ;;
      *)
        case "$base" in $pat) rc=0 ;; esac ;;
    esac
    [ "$nocase_was_off" -eq 1 ] && shopt -u nocasematch
    return "$rc"
  }

  # manifest_text <name>: every copy of <name> from the edited file's directory up to the root, so a workspace's own package.json counts; status 1 when there is none.
  manifest_text() {
    local d="${target%/*}" rc=1
    while case "$d/" in "$root"/*) true ;; *) false ;; esac; do
      [ -f "$d/$1" ] && [ -r "$d/$1" ] && head -c 65536 "$d/$1" 2>/dev/null && rc=0
      d="${d%/*}"
    done
    return "$rc"
  }

  marker_ok() { # $1 stack_marker — 0 = fire, 1 = suppress
    local list="$1" alt m neg req manifest regex mcontent rc
    [ -z "$list" ] || [ "$list" = "-" ] && return 0
    while [ -n "$list" ]; do
      alt="${list%%||*}"
      if [ "$alt" = "$list" ]; then list=""; else list="${list#*||}"; fi
      m="$alt"; neg=0; req=0
      case "$m" in '?'*) req=1; m="${m#'?'}" ;; esac
      case "$m" in '!'*) neg=1; m="${m#!}" ;; esac
      manifest="${m%%~*}"
      regex="${m#*~}"
      [ "$manifest" = "$m" ] && continue
      [ -n "$manifest" ] && [ -n "$regex" ] || continue
      if [ "$manifest" = "@base" ]; then
        mcontent="$base"
      elif [ "$manifest" = "@path" ]; then
        mcontent="$rel"
      elif mcontent=$(manifest_text "$manifest"); then
        :
      else
        [ "$req" -eq 1 ] && return 1
        continue
      fi
      printf '%s' "$mcontent" | grep -qE "$regex" 2>/dev/null
      rc=$?
      [ "$rc" -ge 2 ] && continue
      [ "$neg" -eq 1 ] && rc=$((1 - rc))
      return "$rc"
    done
    return 0
  }

  skill_file() { # $1 plugin root or empty, $2 skill — prints nothing without a root or a file
    [ -n "$1" ] && command -v pr_skill_file >/dev/null 2>&1 && pr_skill_file "$1" "$2"
  }

  nudges=""
  emit_nudge() { # $1 skill, $2 owning_plugin, $3 its root or empty, $4 subject — accumulates; delivered once below.
    # Qualified, as a bare name loads a project's own .claude/skills copy; with a SKILL.md path to Read, as a subagent has no Skill tool.
    local sp="" f
    f=$(skill_file "$3" "$1")
    case "$f" in
      */guide.md)
        nudges="${nudges}$(printf '[ccm-guard] Read the `%s` guide of `%s:%s` for %s and check your change against it: %s' "$1" "$2" "$(pr_guide_host "$f")" "$4" "$f")"$'\n'
        return 0 ;;
      ?*) sp=" (or Read $f)" ;;
    esac
    nudges="${nudges}$(printf '[ccm-guard] Load the `%s:%s` skill for %s%s and check your change against it.' "$2" "$1" "$4" "$sp")"$'\n'
  }

  # At most NUDGE_CAP nudges per call, ranked 0 an import or command row, 1 any other row, 2 the rules.tsv `# nudge-last:` skills, which recur on every file of their language; ties keep target and rules order; a skill left over is not marked fired.
  NUDGE_CAP=2
  last_skills=$(sed -n 's/^# nudge-last:[[:space:]]*//p' "$rules" 2>/dev/null | tr -d '\r' | tr ' \t' '\n\n')
  cands=""; cand_skills=""; seq=0
  add_cand() { # $1 rank, $2 skill, $3 owning_plugin, $4 subject — a skill matched again keeps its lowest rank, with that match's place and subject
    local pr="" old
    printf '%s\n' "$last_skills" | grep -qxF "$2" && set -- 2 "$2" "$3" "$4"
    if printf '%s\n' "$cand_skills" | grep -qxF "$2"; then
      old=$(printf '%s' "$cands" | awk -F'\t' -v s="$2" '$3 == s {print $1; exit}')
      [ "$1" -lt "${old:-0}" ] || return 0
      cands=$(printf '%s' "$cands" | awk -F'\t' -v s="$2" '$3 != s'); [ -z "$cands" ] || cands="$cands"$'\n'
    else
      cand_skills="${cand_skills}$2"$'\n'
    fi
    command -v pr_plugin_root >/dev/null 2>&1 && pr=$(pr_plugin_root "$3")
    [ -n "$pr" ] || pr=- # a tab-IFS `read` collapses an empty field
    seq=$((seq + 1))
    cands="${cands}$1"$'\t'"$seq"$'\t'"$2"$'\t'"$3"$'\t'"$pr"$'\t'"$4"$'\n'
  }

  # A skill already in this context (a Skill call's base-directory line, a Read of its SKILL.md, a qualified Skill call) or already nudged there: one fixed-string grep over the whole transcript, only while a candidate exists, as a tail read misses a session-start load.
  loaded=""
  scan_loaded() {
    local pats="" r s sk pl pr subj f sf tps=()
    [ -n "$cands" ] || return 0
    # A subagent never saw the main context, so it reads only its own transcript, subagents/agent-<id>.jsonl beside the main one (SubagentStart's
    # documented id already reads agent-<id>); in the main session's root the shared state file still dedupes it, in another worktree or repo nothing does.
    case "$aid" in
      '') [ -f "$session_id" ] && [ -r "$session_id" ] && tps+=("$session_id") ;;
      *[!A-Za-z0-9_-]*) ;;
      *)
      if [ "${session_id%.jsonl}" != "$session_id" ]; then
        for f in "${session_id%.jsonl}/subagents/agent-${aid#agent-}.jsonl" "${session_id%.jsonl}"/subagents/workflows/*/"agent-${aid#agent-}.jsonl"; do
          [ -f "$f" ] && [ -r "$f" ] && { tps+=("$f"); break; }
        done
      fi ;;
    esac
    [ "${#tps[@]}" -gt 0 ] || return 0
    while IFS=$'\t' read -r r s sk pl pr subj; do
      [ -n "$sk" ] || continue
      [ "$pr" != - ] || pr=""
      sf=$(skill_file "$pr" "$sk")
      pats="${pats}\"skill\":\"$pl:$sk\""$'\n'"[ccm-guard] Load the \`$pl:$sk\`"$'\n'"[ccm-guard] Read the \`$sk\` guide of \`$pl:"$'\n'
      [ -n "$pr" ] && pats="${pats}Base directory for this skill: $pr/skills/$sk\\n"$'\n'"\"file_path\":\"${sf:-$pr/skills/$sk/SKILL.md}\""$'\n'
    done <<< "$cands"
    loaded=$(printf '%s' "$pats" | grep -ohF -f /dev/stdin -- "${tps[@]}" 2>/dev/null | sort -u)
  }
  is_loaded() { # $1 skill, $2 owning_plugin, $3 its root or empty
    local f
    [ -n "$loaded" ] || return 1
    f=$(skill_file "$3" "$1")
    printf '%s\n' "$loaded" | grep -qxF -e "\"skill\":\"$2:$1\"" -e "Base directory for this skill: $3/skills/$1\\n" -e "\"file_path\":\"${f:-$3/skills/$1/SKILL.md}\""
  }
  # A nudge the transcript holds that this root's state lacks: kept under another git root, or never written (an unwritable state dir).
  is_nudged() { # $1 skill, $2 owning_plugin
    [ -n "$loaded" ] && printf '%s\n' "$loaded" | grep -qxF -e "[ccm-guard] Load the \`$2:$1\`" -e "[ccm-guard] Read the \`$1\` guide of \`$2:"
  }

  nudge_high_matches() {
    fired_now=""; loaded_now=""; seen_now=""
    i=0
    while [ "$i" -lt "${#abs[@]}" ]; do
      set_target "$i"; i=$((i + 1))
      hc=""; [ -r "$target" ] && hc=$(head -c 65536 "$target" 2>/dev/null)
      inline=0; inline_ext && inline=1
      while IFS=$'\t' read -r stype pattern skill plugin conf marker || [ -n "$stype" ]; do
        case "$stype" in ''|'#'*) continue ;; esac
        conf="${conf%$'\r'}"; marker="${marker%$'\r'}"
        [ "$conf" = high ] || continue
        case "$stype" in
          glob) match_glob "$pattern" || continue; rank=1 ;;
          content)
            [ "$inline" = 1 ] && [ -n "$hc" ] || continue
            already_fired "$skill" && continue
            printf '%s' "$hc" | grep -qE "$pattern" 2>/dev/null || continue; rank=0 ;;
          *) continue ;;
        esac
        plugin_installed "$plugin" || continue
        marker_ok "$marker" || continue
        already_fired "$skill" && continue
        add_cand "$rank" "$skill" "$plugin" "$base"
      done < "$rules"
    done
    # A command row has no file, so `@base` and `@path` markers see an empty string.
    base=""; rel=""; target="$root/-"
    while IFS=$'\t' read -r skill plugin marker frag; do
      [ -n "$skill" ] || continue
      plugin_installed "$plugin" || continue
      marker_ok "$marker" || continue
      already_fired "$skill" && continue
      add_cand 0 "$skill" "$plugin" "\`${frag}\`"
    done <<EOF_CMD
$cmd_hits
EOF_CMD
    scan_loaded
    n=0
    while IFS=$'\t' read -r r s skill plugin pr subj; do
      [ -n "$skill" ] || continue
      [ "$pr" != - ] || pr=""
      # Recorded as loaded: otherwise every later edit routing it greps the whole transcript again.
      is_loaded "$skill" "$plugin" "$pr" && { loaded_now="${loaded_now}${skill}"$'\n'; continue; }
      is_nudged "$skill" "$plugin" && { seen_now="${seen_now}${skill}"$'\n'; continue; }
      emit_nudge "$skill" "$plugin" "$pr" "$subj"
      fired_now="${fired_now}${skill}"$'\n'
      n=$((n + 1)); [ "$n" -lt "$NUDGE_CAP" ] || break
    done < <(printf '%s' "$cands" | sort -t $'\t' -k1,1n -k2,2n)
  }

  deliver_nudges() {
    if [ -n "$nudges" ]; then
      jq -cn --arg ctx "${nudges%$'\n'}" --arg ev "$hev" \
        '{hookSpecificOutput:{hookEventName:$ev,additionalContext:$ctx}}'
    fi
  }

  # state_add <key> <names>: each name not yet under <key> in $json joins it.
  state_add() {
    local s
    while IFS= read -r s; do
      [ -n "$s" ] || continue
      json=$(printf '%s' "$json" | jq --arg k "$1" --arg s "$s" \
        'if ((.[$k] // []) | index($s) | not) then .[$k] = ((.[$k] // []) + [$s]) else . end' 2>/dev/null) || return 1
    done <<< "$2"
  }

  persist_state() {
    if [ -n "$fired_now$loaded_now$seen_now" ]; then
      mkdir -p "$state_dir" 2>/dev/null || exit 0
      [ -e "$state_dir/.gitignore" ] || printf '*\n' > "$state_dir/.gitignore" 2>/dev/null
      json='{"fired":[],"loaded":[]}'
      if [ -r "$state_file" ]; then
        existing=$(cat "$state_file" 2>/dev/null)
        printf '%s' "$existing" | jq empty 2>/dev/null && json="$existing"
      fi
      state_add fired "$fired_now" && state_add loaded "$loaded_now" && state_add seen "$seen_now" || exit 0
      printf '%s\n' "$json" > "$state_file" 2>/dev/null || exit 0
    fi
  }

  nudge_high_matches
  # Before persist_state: an unwritable state dir must not swallow a nudge the model should have seen.
  deliver_nudges
  persist_state
} 2>/dev/null
exit 0
