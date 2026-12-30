#!/usr/bin/env bash
# Per-plugin checks sourced by validate.sh, context-budget.sh, official-validate.sh, done-gate.sh and authoring-guard.sh; sourcing sets only host constants and removed-plugin lists.
# Every input is an argument and no caller global is read, except by pc_removed_refs, which reads those lists and PC_REMOVED_PLUGINS_TSV.
# Why, limits, history: rationale/derivations/scripts-lib.md § scripts/lib/plugin-checks.sh

. "$(dirname "${BASH_SOURCE[0]}")/../host-constants.sh" \
  || echo "plugin-checks.sh: cannot source scripts/host-constants.sh — the per-entry description cap is unset" >&2

_PC_REMOVED_TSV_DEFAULT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/removed-plugins.tsv"

# _pc_removed_lists — sets _PC_RR_PLUG (prose_match plug|both) and _PC_RR_MOVED (moved|both) from the removed-plugins ledger, cached by the path read.
# Returns 1 on an unreadable file, a malformed row or an empty list: a stray ( or an empty () alternation would pass or match every file.
# Why, limits, history: rationale/derivations/scripts-lib.md § _pc_removed_lists
_pc_removed_lists() {
  local src="${PC_REMOVED_PLUGINS_TSV:-$_PC_REMOVED_TSV_DEFAULT}" lists plug moved
  [ "$src" = "${_PC_RR_SRC:-}" ] && return 0
  _PC_RR_BAD=$src
  [ -r "$src" ] || return 1
  lists=$(awk -F'\t' '
    /^#/ { next }
    { sub(/\r$/, "") }
    /^[ \t]*$/ { next }
    NF < 5 || $1 !~ /^[a-z0-9][a-z0-9-]*$/ || $4 !~ /^(plug|moved|both|no)$/ { if (!bad) at = FNR; bad = 1; next }
    $4 == "plug" || $4 == "both" { p = p (p == "" ? "" : "|") $1 }
    $4 == "moved" || $4 == "both" { m = m (m == "" ? "" : "|") $1 }
    END { print p "\t" m "\t" at; exit bad }' "$src") || { _PC_RR_BAD="$src:${lists##*$'\t'}"; return 1; }
  plug=${lists%%$'\t'*}
  lists=${lists#*$'\t'}
  moved=${lists%%$'\t'*}
  [ -n "$plug" ] && [ -n "$moved" ] || return 1
  _PC_RR_PLUG=$plug _PC_RR_MOVED=$moved _PC_RR_SRC=$src
}
# Primed at source time: callers run pc_removed_refs in a $(…) subshell, where a cache filled inside the call dies with it.
_pc_removed_lists \
  || echo "plugin-checks.sh: removed-plugins ledger unreadable, empty or malformed: ${_PC_RR_BAD:-${PC_REMOVED_PLUGINS_TSV:-$_PC_REMOVED_TSV_DEFAULT}} — pc_removed_refs fails every file until it is restored" >&2

# pc_skill_budget <skill_md> — a body over 16,000 bytes, or a line over 300 chars outside fences and tables: prints "budget <path> bytes|line-length <n>".
# Misses frontmatter (validate.sh's description linter), fences and table rows, value per byte, any floor, and the line count, which is not gated (bytes are what a load costs).
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_skill_budget
pc_skill_budget() {
  local f="$1" bytes maxlen maxline
  [ -f "$f" ] || return 0
  bytes=$(awk '/^---$/{c++; next} c>=2' "$f" | wc -c | tr -d ' ')
  if [ "$bytes" -gt 16000 ]; then
    printf 'budget %s bytes %s\n' "$f" "$bytes"
    return 1
  fi
  maxline=$(awk '
    /^---$/ { c++; next }
    c < 2   { next }
    /^[[:space:]]*```/ { fence = !fence; next }
    fence   { next }
    /^[[:space:]]*\|/ { next }
    { if (length($0) > len) { len = length($0); ln = NR } }
    END { if (len > 0) print len " " ln }
  ' "$f")
  maxlen=${maxline%% *}
  if [ -n "$maxlen" ] && [ "$maxlen" -gt 300 ]; then
    printf 'budget %s line-length %s :%s\n' "$f" "$maxlen" "${maxline##* }"
    return 1
  fi
  return 0
}

# pc_hook_timeout <plugins_root> — a plugins/*/hooks/hooks.json entry with no `timeout`: prints "hook-timeout <plugin>:<event>:<script>" per entry, returns 1.
# Misses whether the number is right and what a killed hook does (agent-graded, per plugin); with no jq it returns 0.
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_hook_timeout
pc_hook_timeout() {
  local root="${1:-plugins}" bad=0 d p hj
  command -v jq >/dev/null 2>&1 || return 0
  while IFS= read -r d; do
    [ -n "$d" ] || continue
    p=$(basename "$d")
    hj="$d/hooks/hooks.json"
    [ -f "$hj" ] || continue
    while IFS= read -r line; do
      [ -n "$line" ] || continue
      printf 'hook-timeout %s:%s\n' "$p" "$line"
      bad=1
    done < <(jq -r '.hooks // {} | to_entries[] as $e
                    | $e.value[].hooks[]
                    | select(has("timeout") | not)
                    | "\($e.key):\(.command | gsub("\""; "") | split("/") | last)"' "$hj" 2>/dev/null)
  done < <(find "$root" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | sort)
  return $bad
}

# _pc_hook_bare <command> — sets the caller's c to the command without quotes, leading blanks and leading `NAME=value ` assignments (a ccm-* hook sets CLAUDE_PLUGIN_ROOT to its part).
_pc_hook_bare() {
  c=${1//\"/}
  c=${c#"${c%%[![:space:]]*}"}
  while :; do
    case "${c%%=*}" in "$c"|''|*[!A-Za-z0-9_]*) return 0 ;; esac
    case "$c" in *[[:space:]]*) ;; *) return 0 ;; esac
    c=${c#*[[:space:]]}
    c=${c#"${c%%[![:space:]]*}"}
  done
}

# _pc_hook_script <command> <plugin_dir> — the script a hooks.json command runs: quotes, leading assignments and one leading `bash `/`sh ` dropped, ${CLAUDE_PLUGIN_ROOT} replaced.
# Misses an interpreter flag (`bash -e`), any other interpreter, an assigned value holding a blank and arguments after the path; each resolves to no file, so callers skip it.
# Why, limits, history: rationale/derivations/scripts-lib.md § _pc_hook_script
_pc_hook_script() {
  local c
  _pc_hook_bare "$1"
  case "$c" in bash[[:space:]]*|sh[[:space:]]*) c=${c#*[[:space:]]}; c=${c#"${c%%[![:space:]]*}"} ;; esac
  printf '%s' "${c//\$\{CLAUDE_PLUGIN_ROOT\}/"$2"}"
}

# _pc_hook_interp <command> — `bash` or `sh` when the command starts that interpreter, else nothing.
_pc_hook_interp() {
  local c
  _pc_hook_bare "$1"
  case "$c" in bash[[:space:]]*) printf bash ;; sh[[:space:]]*) printf sh ;; esac
}

# pc_hook_shebang <plugins_root> — a hooks.json-registered script not opening `#!/bin/bash`: prints "hook-shebang <plugin>:<script> <first line>", returns 1.
# Misses PATH calls inside, hosts without /bin/bash, sourced helpers, bash/sh-led commands (on purpose); no jq, no check. Escape: `# env-shebang-ok: <host or interpreter>`.
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_hook_shebang
pc_hook_shebang() {
  local root="${1:-plugins}" bad=0 hj d p sh rel first
  command -v jq >/dev/null 2>&1 || return 0
  while IFS= read -r hj; do
    [ -n "$hj" ] || continue
    d=$(dirname "$(dirname "$hj")"); p=$(basename "$d")
    while IFS= read -r sh; do
      [ -n "$sh" ] || continue
      [ -z "$(_pc_hook_interp "$sh")" ] || continue
      sh=$(_pc_hook_script "$sh" "$d")
      [ -f "$sh" ] || continue
      rel=$(basename "$sh")
      IFS= read -r first < "$sh" || true
      case "$first" in '#!/bin/bash'*) continue ;; esac
      grep -qF 'env-shebang-ok:' "$sh" 2>/dev/null && continue
      printf 'hook-shebang %s:%s %s\n' "$p" "$rel" "$first"
      bad=1
    done <<EOF
$(jq -r '.hooks // {} | to_entries[] | .value[]? | .hooks[]?
         | select(.type=="command") | .command | gsub("\""; "")' "$hj" 2>/dev/null | sort -u)
EOF
  done <<EOF
$(find "$root" -mindepth 3 -maxdepth 3 -name hooks.json -print 2>/dev/null | sort)
EOF
  return $bad
}

# _pc_home <plugin_dir> <path> — the folder whose lane.tsv declares <path>: <plugin_dir>/parts/<part> when it lies in one, else <plugin_dir>.
_pc_home() {
  local r=${2#"$1"/parts/}
  case "$2" in "$1"/parts/*/*) printf '%s\n' "$1/parts/${r%%/*}" ;; *) printf '%s\n' "$1" ;; esac
}

# _pc_skill_file <plugin_dir> <name> — prints skills/<name>/SKILL.md, else the guide it was folded into, skills/<host>/references/<name>/guide.md; neither: nothing, returns 1.
_pc_skill_file() {
  local g
  [ -f "$1/skills/$2/SKILL.md" ] && { printf '%s\n' "$1/skills/$2/SKILL.md"; return 0; }
  g=$(find "$1/skills" -mindepth 4 -maxdepth 4 -path "*/references/$2/guide.md" 2>/dev/null | head -n 1)
  [ -n "$g" ] && printf '%s\n' "$g"
}

# _pc_skill_shipped <plugins_root> <name> — true when any plugin ships the skill, or the guide it was folded into.
_pc_skill_shipped() {
  local d
  while IFS= read -r d; do
    _pc_skill_file "$d" "$2" >/dev/null && return 0
  done < <(find "$1" -mindepth 1 -maxdepth 1 -type d 2>/dev/null)
  return 1
}

# pc_cwd_validated <plugins_root> — a hook running `mkdir -p` on a path from payload cwd before `[ -d "$cwd" ]`, a test inside it or `cd "$cwd"`: prints "cwd-unvalidated <plugin>:<script> …".
# Misses a live cwd of another project, taint through a transform, writes other than mkdir -p, sourced scripts; no jq, no check. Escape: `# cwd-mkdir-ok: <why resurrect>`.
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_cwd_validated
pc_cwd_validated() {
  local root="${1:-plugins}" bad=0 hj d p sh rel out
  command -v jq >/dev/null 2>&1 || return 0
  while IFS= read -r hj; do
    [ -n "$hj" ] || continue
    d=$(dirname "$(dirname "$hj")"); p=$(basename "$d")
    while IFS= read -r sh; do
      [ -n "$sh" ] || continue
      sh=$(_pc_hook_script "$sh" "$d")
      [ -f "$sh" ] || continue
      grep -qF 'cwd-mkdir-ok:' "$sh" 2>/dev/null && continue
      rel=$(basename "$sh")
      out=$(awk '
        BEGIN { seeded = 0; validated = 0; tainted["cwd"] = 1 }
        {
          line = $0
          t = line; sub(/^[ \t]+/, "", t)
          if (t ~ /^#/) next                       # headers DISCUSS the pattern
          sub(/[ \t]*#.*$/, "", line)              # and so do trailing comments
          if (line ~ /cwd[ \t]*=.*\.cwd/) { seeded = 1; next }
          if (!seeded) next
          if (line ~ /-d[ \t]+"\$\{?cwd\}?"/)         validated = 1
          if (line ~ /-[defrswx][ \t]+"\$\{?cwd\}?\//) validated = 1
          if (line ~ /cd[ \t]+"\$\{?cwd\}?"/)         validated = 1
          if (match(line, /^[ \t]*(local[ \t]+)?[A-Za-z_][A-Za-z0-9_]*=/)) {
            lhs = substr(line, RSTART, RLENGTH)
            sub(/^[ \t]*(local[ \t]+)?/, "", lhs); sub(/=$/, "", lhs)
            rhs = substr(line, RSTART + RLENGTH)
            for (v in tainted) if (rhs ~ ("\\$" v "/") || rhs ~ ("\\$\\{" v "\\}/")) { tainted[lhs] = 1; break }
          }
          if (line ~ /mkdir[ \t]+-p/ && !validated) {
            for (v in tainted)
              if (line ~ ("\\$" v "[/\"]") || line ~ ("\\$\\{" v "\\}")) { printf "%d:%s", FNR, t; exit }
          }
        }' "$sh")
      [ -z "$out" ] && continue
      printf 'cwd-unvalidated %s:%s %s\n' "$p" "$rel" "$out"
      bad=1
    done <<EOF
$(jq -r '.hooks // {} | to_entries[] | .value[]? | .hooks[]?
         | select(.type=="command") | .command | gsub("\""; "")' "$hj" 2>/dev/null | sort -u)
EOF
  done <<EOF
$(find "$root" -mindepth 3 -maxdepth 3 -name hooks.json -print 2>/dev/null | sort)
EOF
  return $bad
}

# pc_state_root <plugins_root> — a registered hook building a path from `$cwd/.claude` instead of cc_state_root: prints "state-root-raw <plugin>:<script> <line>:<stmt>", returns 1.
# Misses the cwd copied to another variable, $PWD in model-run scripts, an ignored cc_state_root result; comment lines skipped. Escape: `# state-root-ok: <why per-directory>`.
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_state_root
pc_state_root() {
  local root="${1:-plugins}" bad=0 hj d p sh out
  command -v jq >/dev/null 2>&1 || return 0
  while IFS= read -r hj; do
    [ -n "$hj" ] || continue
    d=$(dirname "$(dirname "$hj")"); p=$(basename "$d")
    while IFS= read -r sh; do
      [ -n "$sh" ] || continue
      sh=$(_pc_hook_script "$sh" "$d")
      [ -f "$sh" ] || continue
      grep -qF 'state-root-ok:' "$sh" 2>/dev/null && continue
      out=$(awk '
        { t = $0; sub(/^[ \t]+/, "", t); if (t ~ /^#/) next
          if ($0 ~ /\$\{?cwd\}?"?\/\.claude/) { printf "%d:%s", FNR, t; exit } }' "$sh")
      [ -z "$out" ] && continue
      printf 'state-root-raw %s:%s %s\n' "$p" "$(basename "$sh")" "$out"
      bad=1
    done <<HOOKS
$(jq -r '.hooks // {} | to_entries[] | .value[]? | .hooks[]?
         | select(.type=="command") | .command | gsub("\""; "")' "$hj" 2>/dev/null | sort -u)
HOOKS
  done <<FILES
$(find "$root" -mindepth 3 -maxdepth 3 -name hooks.json -print 2>/dev/null | sort)
FILES
  return $bad
}

# pc_shared_blocks <plugins_root> <blocks_dir> — a .sh defining a function owned by a templates/blocks/ block (pairs below) without the block byte-for-byte: prints "shared-block-drift <path> <block>".
# Misses a hook reimplementing the helper under another name, or calling it without defining it (its own harness catches that).
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_shared_blocks
pc_shared_blocks() {
  local root="${1:-plugins}" bdir="${2:-templates/blocks}" bad=0 f blk content fn name pair
  for pair in state-root:cc_state_root bash-write-targets:cc_bash_write_targets bash-write-chunks:cc_bash_write_chunks option-resolver:cc_option plugin-state:cc_plugin_state heredoc-bodies:cc_strip_heredoc_bodies 'bash-write-effects:cc_bash_(effects_mark|write_effects)' 'prompt-shape:cc_prompt_[a-z_]+' 'write-scope:cc_scope_[a-z]+' quote-match:cc_quote_match process-cost:cc_process_cost phase-file:cc_phase_file phase-guard:cc_phase_guard 'phase-writer:cc_phase_(writer|newest|run)' 'run-live:cc_run_(live|scopes)' 'run-state:cc_run_(state|get)' 'card-file:cc_card_(file|depends)' milestone-heading:cc_milestone_awk 'build-ask:cc_build_ask[a-z_]*' human-prompt:cc_human_jq; do
    name=${pair%%:*}; fn=${pair#*:}
    [ -r "$bdir/$name.md" ] || continue
    blk=$(cat "$bdir/$name.md")
    while IFS= read -r f; do
      [ -n "$f" ] || continue
      content=$(cat "$f")
      [[ "$content" == *"$blk"* ]] && continue
      printf 'shared-block-drift %s %s\n' "$f" "$name.md"
      bad=1
    done <<DEFS
$(grep -rlE "^[[:space:]]*$fn\(\)[[:space:]]*\{" "$root" --include='*.sh' 2>/dev/null | sort)
DEFS
  done
  return $bad
}

# pc_changelog_versions <plugins_root> — a plugin CHANGELOG.md holding one `## <version>` heading twice: prints "changelog-duplicate-version <path> <version>".
# Misses a duplicate entry under two different headings, a heading not starting with a digit, and a damaged entry body.
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_changelog_versions
pc_changelog_versions() {
  local root="${1:-plugins}" bad=0 f v
  for f in "$root"/*/CHANGELOG.md; do
    [ -f "$f" ] || continue
    while IFS= read -r v; do
      [ -n "$v" ] || continue
      printf 'changelog-duplicate-version %s %s\n' "$f" "$v"
      bad=1
    done <<VERSIONS
$(sed -n 's/^## \([0-9][^ ]*\).*/\1/p' "$f" | LC_ALL=C sort | uniq -d)
VERSIONS
  done
  return $bad
}

# pc_phase_handwrite <plugins_root> — a command, agent or skill .md telling the model to write the phase sentinel's JSON, or to rm,
# delete or remove (whole words: "confirm" and "format" are not rm) a file within 80 characters before `cc-phase/`: prints "phase-handwrite <path> <match>". Misses a script or hook doing it, and "removes", "deleted" and the like.
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_phase_handwrite
pc_phase_handwrite() {
  local root="${1:-plugins}" bad=0 f m
  while IFS= read -r f; do
    [ -f "$f" ] || continue
    m=$(tr '\n' ' ' < "$f" | LC_ALL=C grep -oiE '(^|[^a-z])(rm|delete|remove)([^a-z]|$).{0,80}cc-phase/|\{ *\\?"phase\\?" *:' | head -n 1)
    [ -n "$m" ] || continue
    printf 'phase-handwrite %s %s\n' "$f" "$m"
    bad=1
  done <<FILES
$( { ls "$root"/*/commands/*.md "$root"/*/agents/*.md 2>/dev/null; find "$root"/*/skills -name '*.md' 2>/dev/null; } | LC_ALL=C sort)
FILES
  return $bad
}

# pc_switch_reads <hook> — the off-switch names one hook reads, sorted: `${NAME:-`, `plugin_switch=NAME`, `cc_option NAME`; in a module `$.env.get('NAME')`, and registerSuggestion( as CC_SUGGEST.
# One source for every reader of off switches. Skips comment lines and host variables; never pass it cc-kit.ts, which reads CC_SUGGEST in every mod.
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_switch_reads
pc_switch_reads() {
  local shape='CC_[A-Z0-9_]+|CLAUDE_[A-Z0-9_]+|[A-Z0-9_]+_BOOST|[A-Z0-9_]+_STOP_GATE'
  { grep -ohE "\\\$\\{($shape):-" "$1" | sed -E 's/^\$\{//; s/:-$//'
    grep -ohE '^[[:space:]]*plugin_switch=[A-Z0-9_]+' "$1" | sed -E 's/.*=//'
    grep -v '^[[:space:]]*#' "$1" \
      | grep -oE "cc_option[[:space:]]+[\"']?[A-Za-z0-9_]+" \
      | sed -E "s/^cc_option[[:space:]]+[\"']?//" | grep -xE "$shape"
    case $1 in
      *.ts|*.tsx|*.mts|*.cts|*.js|*.mjs)
        grep -vE '^[[:space:]]*(//|/?\*)' "$1" \
          | grep -oE "\\\$\\.env\\.get\\([\"']($shape)[\"']\\)" | sed -E "s/^.*\\([\"']//; s/[\"']\\)$//"
        # awk reads to EOF: a piped `grep -q` exits early, and under pipefail SIGPIPE drops the switch.
        awk '/^[[:space:]]*(\/\/|\/?\*)/ { next }
             /(^|[^A-Za-z0-9_$])registerSuggestion\(/ { found = 1 }
             END { if (found) print "CC_SUGGEST" }' "$1" ;;
    esac
  } 2>/dev/null \
    | grep -vxE 'CLAUDE_PLUGIN_ROOT|CLAUDE_PROJECT_DIR|CLAUDE_CONFIG_DIR|CLAUDE_CODE_SESSION_ID|CLAUDE_CODE_ENTRYPOINT|CLAUDE_PLUGIN_DATA' \
    | LC_ALL=C sort -u
  return 0
}

# pc_switch_listed <plugins_root> — an off switch that a script or module in hooks/ or parts/<part>/hooks/ reads (pc_switch_reads) with no row in its plugin's README, the name in the second column: prints "switch-unlisted <plugin> <NAME> <file>", returns 1.
# Misses a read pc_switch_reads cannot see, one in a script outside those folders, a row with a wrong default or text, and a declared option no hook reads.
# Why, limits, history: rationale/derivations/scripts.md § Switch listed in the README
pc_switch_listed() {
  local root="${1:-plugins}" bad=0 f p v
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    p=${f#"$root"/}; p=${p%%/*}
    while IFS= read -r v; do
      [ -n "$v" ] || continue
      grep -qE "^\|[^|]*\|[[:space:]]*\`$v\`[[:space:]]*\|" "$root/$p/README.md" 2>/dev/null && continue
      printf 'switch-unlisted %s %s %s\n' "$p" "$v" "${f#"$root/$p/"}"
      bad=1
    done <<SWITCHES
$(pc_switch_reads "$f")
SWITCHES
  done <<HOOKS
$(find "$root"/*/hooks "$root"/*/parts/*/hooks -type f \( -name '*.sh' -o -name '*.ts' -o -name '*.tsx' -o -name '*.mts' \
  -o -name '*.cts' -o -name '*.js' -o -name '*.mjs' \) ! -name cc-kit.ts 2>/dev/null | LC_ALL=C sort)
HOOKS
  return $bad
}

# pc_offswitch_named <plugins_root> — a registered hook that can refuse (deny/ask, exit 2, decision block) and reads an off switch it names in no non-comment prose: "offswitch-unnamed …".
# Gates the file, not each refusal message (agent-graded); misses a wrong switch, one read another way or via a variable. Escape: `# offswitch-ok: <why not tell the user>`.
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_offswitch_named
pc_offswitch_named() {
  local root="${1:-plugins}" bad=0 hj d p sh rel sw named
  command -v jq >/dev/null 2>&1 || return 0
  while IFS= read -r hj; do
    [ -n "$hj" ] || continue
    d=$(dirname "$(dirname "$hj")"); p=$(basename "$d")
    while IFS= read -r sh; do
      [ -n "$sh" ] || continue
      sh=$(_pc_hook_script "$sh" "$d")
      [ -f "$sh" ] || continue
      grep -qF 'offswitch-ok:' "$sh" 2>/dev/null && continue
      # Refusal-capable by any channel; comment lines are stripped, so a header DISCUSSING exit 2 does not bring a hook into scope.
      grep -v '^[[:space:]]*#' "$sh" \
        | grep -qE 'permissionDecision[^,}]*(deny|ask)|permissionDecision:[[:space:]]*\$|exit 2|decision\\?"?[[:space:]]*:[[:space:]]*\\?"block' || continue
      sw=$(pc_switch_reads "$sh")
      [ -n "$sw" ] || continue
      named=0
      while IFS= read -r v; do
        [ -n "$v" ] || continue
        grep -v '^[[:space:]]*#' "$sh" \
          | sed -E "s/cc_option[[:space:]]+[\"']?[A-Za-z0-9_]+//g" \
          | grep -qE "[^A-Z_$\{]$v" && { named=1; break; }
      done <<EOF
$sw
EOF
      [ "$named" -eq 1 ] && continue
      rel=$(basename "$sh")
      printf 'offswitch-unnamed %s:%s %s\n' "$p" "$rel" "$(printf '%s' "$sw" | tr '\n' ' ' | sed 's/ $//')"
      bad=1
    done <<EOF
$(jq -r '.hooks // {} | to_entries[] | .value[]? | .hooks[]?
         | select(.type=="command") | .command | gsub("\""; "")' "$hj" 2>/dev/null | sort -u)
EOF
  done <<EOF
$(find "$root" -mindepth 3 -maxdepth 3 -name hooks.json -print 2>/dev/null | sort)
EOF
  return $bad
}

# pc_version_stamp_tail <plugins_root> — a SKILL.md whose frontmatter claims pinned, version leverage or installed version, with no npm:/composer:/pypi: tail on its `Last verified` stamp.
# Prints "version-stamp-tail <plugin>:<skill> <why>". Misses a false tail, other phrasings, body-only claims, other registries. Escape: `<!-- version-tail-ok: <the source> -->`.
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_version_stamp_tail
pc_version_stamp_tail() {
  local root="${1:-plugins}" bad=0 f p s fm stamp
  for f in "$root"/*/skills/*/SKILL.md; do
    [ -f "$f" ] || continue
    grep -qF 'version-tail-ok:' "$f" && continue
    fm=$(awk 'BEGIN{n=0} /^---$/{n++; next} n==1{print} n>=2{exit}' "$f")
    printf '%s\n' "$fm" | grep -qiE 'pinned|version leverage|installed version' || continue
    p=$(basename "$(dirname "$(dirname "$(dirname "$f")")")")
    s=$(basename "$(dirname "$f")")
    stamp=$(grep -m1 'Last verified' "$f")
    if [ -z "$stamp" ]; then
      printf 'version-stamp-tail %s:%s no "Last verified" stamp at all\n' "$p" "$s"
    elif ! printf '%s' "$stamp" | grep -qE '(npm|composer|pypi):'; then
      printf 'version-stamp-tail %s:%s stamp has no npm:/composer:/pypi: tail\n' "$p" "$s"
    else
      continue
    fi
    bad=1
  done
  return $bad
}

# pc_command_arg_hint <plugins_root> — a commands/*.md whose body reads $ARGUMENTS or $<n> with no `argument-hint:` in its frontmatter: prints "command-arg-hint <plugin>:<cmd>", returns 1.
# Misses a hint that misdescribes the input (agent-graded) and input taken without naming $ARGUMENTS; over-reports a `$1` in a shell fence.
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_command_arg_hint
pc_command_arg_hint() {
  local root="${1:-plugins}" bad=0 f p body fm
  for f in "$root"/*/commands/*.md; do
    [ -f "$f" ] || continue
    p=$(basename "$(dirname "$(dirname "$f")")")
    body=$(awk 'BEGIN{n=0} /^---$/{n++; next} n>=2{print}' "$f")
    fm=$(awk 'BEGIN{n=0} /^---$/{n++; next} n==1{print}' "$f")
    # Here-strings, not pipes: an early-exiting grep -q broke the writer's pipe in CI (run 40210716420).
    grep -qE '\$ARGUMENTS|\$[0-9]' <<<"$body" || continue
    grep -q '^argument-hint:' <<<"$fm" && continue
    printf 'command-arg-hint %s:%s\n' "$p" "$(basename "$f" .md)"
    bad=1
  done
  return $bad
}

# pc_plugin_refs <plugins_root> — prints each plugin whose skills/ reference .md (every .md but SKILL.md, generated excluded) pass 160,000 B; always returns 0. A report for a WARN, not a gate.
# Bytes on disk: a reference costs context only when a body sends the model to read it, and nothing here knows which are read.
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_plugin_corpus
pc_plugin_refs() {
  local root="${1:-plugins}" cap=160000 d pl bytes
  while IFS= read -r d; do
    [ -n "$d" ] || continue
    pl=$(basename "$(dirname "$d")")
    bytes=$(find "$d" -type f -name '*.md' ! -name 'SKILL.md' 2>/dev/null | while IFS= read -r f; do
      head -c 400 "$f" 2>/dev/null | grep -qi 'generated' && continue
      wc -c < "$f" 2>/dev/null
    done | awk '{s+=$1} END {printf "%d", s+0}')
    [ "$bytes" -gt "$cap" ] && printf '%s (%s B of references)\n' "$pl" "$bytes"
  done < <(find "$root" -mindepth 2 -maxdepth 2 -type d -name skills 2>/dev/null | sort)
  return 0
}

# pc_jargon <md_path> — internal taskmaster vocabulary shapes outside an ordinary-English rescue list: prints the matches comma-joined, returns 1.
# A heuristic, not a parser: misses a leak sharing a line with a rescued phrase, and unrescued English false-positives (escape `<!-- jargon-ok -->`).
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_jargon
pc_jargon() {
  local f="$1" hit jargon rescue
  [ -f "$f" ] || return 0
  jargon='(^|[^[:alnum:]])(cards? #?[0-9][0-9]|finding #[0-9]|smoke[ -]test #?[0-9]|the back-?log)'
  rescue='(credit|debit|gift|payment|loyalty|graphics|SIM|library|report) card|card (number|reader|holder)|(product|sprint|issue|story|user|work) backlog|backlog of|(finding|smoke[ -]test) #?[0-9]+ (in|of|from) '
  hit=$(grep -viF '<!-- jargon-ok -->' "$f" \
        | grep -ivE "$rescue" \
        | grep -iEo "$jargon" \
        | sed 's/^[^[:alnum:]]//' | sort -u | tr '\n' ',' | sed 's/,$//')
  [ -z "$hit" ] && return 0
  printf '%s\n' "$hit"
  return 1
}

# pc_removed_refs <md_path> — a removed plugin (scripts/removed-plugins.tsv), skill or command in a reference shape, or claude-api not called built-in: prints the hits comma-joined, returns 1.
# Misses capitalised names and capability-breadth staleness; an unreadable or malformed ledger fails closed. Lines discussing a removal pass, others need `<!-- removed-ok -->`.
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_removed_refs
pc_removed_refs() {
  local f="$1" b plug skills cmds shapes rescue hit capi
  [ -f "$f" ] || return 0
  _pc_removed_lists || {
    printf 'removed-plugins ledger unreadable, empty or malformed: %s — not this file; restore scripts/removed-plugins.tsv or unset PC_REMOVED_PLUGINS_TSV\n' \
      "${_PC_RR_BAD:-${PC_REMOVED_PLUGINS_TSV:-$_PC_REMOVED_TSV_DEFAULT}}"
    return 1
  }
  b='[^[:alnum:]-]'
  # Why each name sits in $plug, $moved or neither: its reason column in scripts/removed-plugins.tsv.
  plug=$_PC_RR_PLUG
  # $moved gets only the plugin-reference shapes: most of those names live on as skill names, npm packages or ordinary words.
  moved=$_PC_RR_MOVED
  bm='[^[:alnum:]/@.-]'   # moved-name boundary: `@inertiajs/vite plugin` is a package, not ours
  # Hyphenates and surveyed bare words only: a bare word must dangle wherever it appears, which is why i18n is absent.
  skills='react-best-practices|css3-best-practices|css-grid-best-practices|flexbox-best-practices|bootstrap-best-practices|simplicity-principles|surgical-coding|strategy-catalog|database-design|opinion-round|task-orchestration|php-best-practices|mysql-best-practices|postgresql-best-practices|vue3-best-practices|nuxt-best-practices|livewire-best-practices|node-backend-best-practices|react-server-state|react-data-grid|terse-crew|terse-commit|terse-compress|real-preview|design-session|estimation'
  # Removed commands and skills folded into references, fully qualified: the plugin half is live, the artifact half ordinary English or a live file name.
  cmds='approaches:size|api-design:graphql-grpc|api-design:docs-upkeep|craft-layer:interaction-fx|craft-layer:kinetic-typography|craft-layer:page-transitions|craft-layer:physics-motion|craft-layer:webgl-effects'
  # Append a shape, never replace one: the ($skills) and ($cmds) clauses are the only guard on removed skill and command names.
  # Write a backtick as \` here, never \\\`: that hands grep \`, GNU grep's start-of-buffer anchor, so the shape fires on macOS and never on Linux CI.
  shapes="/($moved):|\`($moved):[a-z][a-z0-9-]*|(^|$b)plugins/($moved)($b|\$)|(^|$bm)($moved)@|\\*\\*($moved)\\*\\*|(^|$bm)($moved)\`? plugins?($b|\$)|\\*\\*($plug)\\*\\*|(^|$b)($plug)\`? (plugins?|bundles?)($b|\$)|(^|$b)plugins/($plug)($b|\$)|(^|$b)($plug)@|(→|->) ?\`?($plug)($b|\$)|/($plug):|(^|$b)\`($plug)\`($b|\$)|(^|$b)($skills)($b|\$)|(^|$b)($cmds)($b|\$)"
  # Lines discussing a removal stay legal unmarked; each phrase is quoted from a shipped disclosure.
  rescue="(was|were|been|are|is) (removed|merged|retired)|merged into|no longer|plugins? (were|was)($b|\$)"
  # Blank npm:<pkg>@<ver> first: $bm excludes /@.- but not ':', so a package pin read as a plugin reference; then the colon of "~/.claude/<name>: text", a path and no command.
  hit=$(grep -vF '<!-- removed-ok -->' "$f" \
        | sed -E -e 's/npm:(@[^ ]+\/)?[^ ]+@[0-9]+(\.[0-9]+)?/npm-pin/g' -e 's#(/[a-z0-9-]+):([[:space:]]|$)#\1 \2#g' \
        | grep -viE "$rescue" \
        | grep -Eo "$shapes" \
        | sed -e 's/^[^[:alnum:]*]*//' -e 's/[^[:alnum:]*]*$//' | sort -u | tr '\n' ',' | sed 's/,$//')
  capi=$(grep -vF '<!-- removed-ok -->' "$f" \
        | grep -ivE 'built-in|external|harness-provided' \
        | grep -Eo "(^|$b)claude-api($b|\$)" \
        | sed -e 's/^[^[:alnum:]]*//' -e 's/[^[:alnum:]]*$//' | sort -u | tr '\n' ',' | sed 's/,$//')
  if [ -z "$hit" ] && [ -z "$capi" ]; then
    return 0
  fi
  printf '%s\n' "$hit${hit:+${capi:+,}}$capi"
  return 1
}

# pc_doc_location <plugins/<name>/…md> <allow_regex> — a plugin .md whose path below plugins/<name>/ misses the caller's allow regex: prints "doc-location <path>", returns 1.
# Path only: it reads no content, and which files reach it is validate.sh's choice.
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_doc_location
pc_doc_location() {
  local mdf="$1" allow="$2" rel
  rel=${mdf#plugins/*/}
  printf '%s\n' "$rel" | grep -qE "$allow" && return 0
  printf 'doc-location %s\n' "$mdf"
  return 1
}

# pc_rules_cofire <rules_tsv> <corpus_dir> — two content rows whose regexes both match one corpus file, unblessed by `# co-fire-ok: content <a> <b>`: prints "cofire <a> <b> <file>", returns 1.
# Proves nothing about code shapes the hand-written corpus lacks, nor whether a blessed co-fire is wise.
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_rules_cofire
pc_rules_cofire() {
  local f="$1" corpus="$2" rc=0
  [ -f "$f" ] || return 0
  [ -d "$corpus" ] || return 0
  local blessed pats skills n i j
  blessed=$(grep '^# co-fire-ok:[[:space:]]*content ' "$f" 2>/dev/null \
            | sed 's/^# co-fire-ok:[[:space:]]*content //')
  local -a P S
  while IFS="$(printf '\t')" read -r kind pat skill rest; do
    [ "$kind" = content ] || continue
    P+=("$pat"); S+=("$skill")
  done < <(grep -v '^#' "$f")
  n=${#P[@]}
  for (( i=0; i<n; i++ )); do
    for (( j=i+1; j<n; j++ )); do
      local hit=""
      for c in "$corpus"/*; do
        [ -f "$c" ] || continue
        if grep -qE "${P[$i]}" "$c" 2>/dev/null && grep -qE "${P[$j]}" "$c" 2>/dev/null; then
          hit="$(basename "$c")"; break
        fi
      done
      [ -n "$hit" ] || continue
      printf '%s\n' "$blessed" | grep -qE "(^|[[:space:]])${S[$i]}([[:space:]]|$)" \
        && printf '%s\n' "$blessed" | grep -qE "(^|[[:space:]])${S[$j]}([[:space:]]|$)" \
        && printf '%s\n' "$blessed" | grep -q "${S[$i]} ${S[$j]}\|${S[$j]} ${S[$i]}" && continue
      printf 'cofire %s %s %s\n' "${S[$i]}" "${S[$j]}" "$hit"
      rc=1
    done
  done
  return $rc
}

# pc_rules_overlap <rules_tsv> — two high-confidence glob rows with one pattern, not told apart by differing stack markers or `# co-fire-ok: <pattern> <a> <b>`: prints "overlap <pattern> <a> <b>".
# Content and low-confidence rows are never flagged; subsumption (*.php vs *.blade.php) is out of scope by design.
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_rules_overlap
pc_rules_overlap() {
  local f="$1"
  [ -f "$f" ] || return 0
  awk -F'\t' '
    { sub(/\r$/, "") }
    /^# co-fire-ok:/ {
      line = $0
      sub(/^# co-fire-ok:[[:space:]]*/, "", line)
      n = split(line, t, /[[:space:]]+/)
      if (n >= 3) {
        ok[t[1] SUBSEP t[2] SUBSEP t[3]] = 1
        ok[t[1] SUBSEP t[3] SUBSEP t[2]] = 1
      }
      next
    }
    /^#/ { next }
    $1 == "glob" && $5 == "high" {
      m = $6; if (m == "-") m = ""
      # mirror marker_ok fail-open: a marker route.sh would ignore (no "~",
      # empty manifest or regex) must not count as a discriminator here
      if (m != "" && m !~ /^!?[^~]+~.+/) m = ""
      k = $2; cnt[k]++
      skill[k, cnt[k]] = $3; mark[k, cnt[k]] = m
    }
    END {
      bad = 0
      for (k in cnt)
        for (i = 1; i <= cnt[k]; i++)
          for (j = i + 1; j <= cnt[k]; j++) {
            a = skill[k, i]; b = skill[k, j]
            if (a == b) continue
            am = mark[k, i]; bm = mark[k, j]
            if (am != "" && bm != "" && am != bm) continue
            if (ok[k SUBSEP a SUBSEP b]) continue
            printf "overlap %s %s %s\n", k, a, b
            bad = 1
          }
      exit bad
    }' "$f"
}

# pc_rules_reachable <rules_tsv> — a routing row that can never fire: a glob with a / outside `**/dir/**` (route.sh matches basenames), or a content or command ERE that does not compile.
# Prints "unreachable <kind> <pattern> <skill>", returns 1. Structural only: never proves a real file matches.
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_rules_reachable
pc_rules_reachable() {
  local tsv="$1" bad=0 kind pattern skill rest
  [ -f "$tsv" ] || return 0
  while IFS=$'\t' read -r kind pattern skill rest; do
    case "$kind" in ''|'#'*) continue ;; esac
    [ -n "$pattern" ] || continue
    case "$kind" in
      glob)
        # The only path-aware form route.sh implements.
        case "$pattern" in '**/'*'/**') continue ;; esac
        # Anything else is basename-matched; a `/` makes it unmatchable.
        case "$pattern" in
          */*) printf 'unreachable glob %s %s\n' "$pattern" "$skill"; bad=1 ;;
        esac ;;
      content|command)
        # A `command` row's ERE runs against the Bash command string; same compile test.
        printf '' | grep -qE "$pattern" 2>/dev/null
        [ $? -gt 1 ] && { printf 'unreachable %s %s %s\n' "$kind" "$pattern" "$skill"; bad=1; } ;;
    esac
  done < "$tsv"
  return $bad
}

# pc_rules_owner <rules_tsv> [plugins_root] — a routing row whose col-4 plugin ships its col-3 name neither as a skill nor as a guide, or has no col 4: prints "rules-owner <skill> <plugin|(missing)>", returns 1.
# Author-time existence only: not whether the plugin is installed (route.sh's runtime filter), the row fires, or it collides.
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_rules_owner
pc_rules_owner() {
  local tsv="$1" root="${2:-plugins}" bad=0 kind pattern skill plugin rest
  [ -f "$tsv" ] || return 0
  # `|| [ -n "$kind" ]` mirrors route.sh: an unterminated final row is live at runtime.
  while IFS=$'\t' read -r kind pattern skill plugin rest || [ -n "$kind" ]; do
    case "$kind" in ''|'#'*) continue ;; esac
    if [ -z "$plugin" ]; then
      printf 'rules-owner %s (missing)\n' "$skill"; bad=1; continue
    fi
    _pc_skill_file "$root/$plugin" "$skill" >/dev/null || { printf 'rules-owner %s %s\n' "$skill" "$plugin"; bad=1; }
  done < "$tsv"
  return $bad
}

# pc_host_overlap <md_path> — a plugin skill or command named like a Claude Code built-in in $hosts: prints "hostoverlap <path> <name>", returns 1. Escape: `<!-- host-ok -->`.
# Name equality only: a differently named skill restating a built-in passes, and the roster goes stale when the host ships a new one.
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_host_overlap
pc_host_overlap() {
  local f="$1" bad=0 name host
  [ -f "$f" ] || return 0
  # Built-ins as of CLI 2.1.355 (code.claude.com/docs/en/commands plus a session listing); older names stay, UI commands and aliases never list.
  local hosts="dataviz artifact-design artifact-capabilities skill-creator claude-api update-config keybindings-help fewer-permission-prompts claude-in-chrome simplify code-review security-review run init loop schedule verify batch deep-research goal skill-doctor artifact-diagramming artifact-components claude-code-docs commit debug design-sync doctor explain-usage insights memory-types plugin-authoring pr run-skill-generator team-onboarding workflow-authoring design motion slides whiteboard ship steward eval-builder claude-approvals"
  # Commands too: the host merged commands into skills, so a command competes for a trigger by description like a skill.
  case "$f" in
    */skills/*/SKILL.md) name=$(basename "$(dirname "$f")") ;;
    */commands/*.md)     name=$(basename "$f" .md) ;;
    *) return 0 ;;
  esac
  grep -qF '<!-- host-ok -->' "$f" && return 0
  for host in $hosts; do
    if [ "$name" = "$host" ]; then
      printf 'hostoverlap %s %s\n' "$f" "$name"; bad=1
    fi
  done
  return $bad
}

# pc_cmd_skill_shadow [plugins_root] — one plugin shipping commands/<n>.md and skills/<n>/SKILL.md: prints "shadow <plugin>:<n>", returns 1. Escape: `<!-- shadow-ok: <why> -->`, reason non-empty.
# Misses cross-plugin pairs, paths outside the default dirs, nested commands, project skills, a skill `name:` unlike its dir, and whether a marker's reason is true.
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_cmd_skill_shadow
pc_cmd_skill_shadow() {
  local root="${1:-plugins}" bad=0 cmd pdir name
  for cmd in "$root"/*/commands/*.md; do
    [ -f "$cmd" ] || continue
    pdir=${cmd%/commands/*}
    name=$(basename "$cmd" .md)
    ls "$pdir/skills" 2>/dev/null | grep -qxF "$name" || continue
    [ -f "$pdir/skills/$name/SKILL.md" ] || continue
    grep -qE '<!-- shadow-ok:[[:space:]]*[^[:space:]>-][^>]*-->' "$cmd" && continue
    printf 'shadow %s:%s\n' "${pdir##*/}" "$name"
    bad=1
  done
  return $bad
}

# pc_lanes_vocabulary [plugins_root] [vocab_file] — a lane.tsv `owns` noun absent from scripts/lane-vocabulary.txt, or no such file: prints "lane-vocab <file> <noun>", returns 1.
# Bookkeeping only: nothing proves two nouns mean different things or stops a near-duplicate line; the catch is a human reading the list.
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_lanes_vocabulary
pc_lanes_vocabulary() {
  local root="${1:-plugins}" vocab="${2:-scripts/lane-vocabulary.txt}" bad=0 f line owns
  # A missing vocabulary fails: returning 0 would let a deleted file disable this gate silently.
  if [ ! -f "$vocab" ]; then printf 'lane-vocab MISSING %s\n' "$vocab"; return 1; fi
  while IFS= read -r f; do
    [ -f "$f" ] || continue
    # `|| [ -n "$line" ]`: the awk-based lane checks see an unterminated last row, so this one must too.
    while IFS= read -r line || [ -n "$line" ]; do
      case "$line" in ''|'#'*) continue ;; esac
      line=${line%$'\r'}
      # -s: a line with no tab is skipped, not reported whole as an undeclared noun.
      owns=$(printf '%s' "$line" | cut -s -f4)
      [ -n "$owns" ] || continue
      case "$owns" in owns) continue ;; esac
      grep -qxF "$owns" "$vocab" 2>/dev/null && continue
      printf 'lane-vocab %s %s\n' "$f" "$owns"; bad=1
    done < "$f"
  done < <(_pc_lane_files "$root")
  return $bad
}

# pc_twin_files [plugins_root] — a file marked `# TWIN: <path> is an identical copy save this line.` that differs from its partner outside the TWIN lines: prints "twin <a> <b>".
# <path> is read from the repo root, as parts/… from the file's own plugin, or as plugins/<part>/… in any plugin's parts/. Gates sameness, not which copy is right; sees only declared pairs.
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_twin_files
pc_twin_files() {
  local root="${1:-plugins}" f partner bad=0 a b at
  while IFS= read -r f; do
    [ -f "$f" ] || continue
    partner=$(sed -n 's/^# TWIN: \([^ ]*\) is an identical copy save this line.*/\1/p' "$f" | head -1)
    # A reworded marker fails loud: skipping an empty partner would retire the gate while both files still read as a pair.
    if [ -z "$partner" ]; then
      printf 'twin %s (unparseable marker — expected: # TWIN: <path> is an identical copy save this line)\n' "$f"
      bad=1; continue
    fi
    if [ ! -f "$partner" ]; then
      at=""
      case "$partner" in
        parts/*)     at=${f#"$root"/}; at="$root/${at%%/*}/$partner" ;;
        plugins/*/*) at=${partner#plugins/}; at=$(find "$root" -path "$root/*/parts/$at" -type f 2>/dev/null) ;;
      esac
      [ -f "$at" ] && partner=$at
    fi
    if [ "$partner" = "$f" ]; then printf 'twin %s (declares itself)\n' "$f"; bad=1; continue; fi
    if [ ! -f "$partner" ]; then
      printf 'twin %s %s\n' "$f" "$partner(missing)"; bad=1; continue
    fi
    a=$(grep -vF '# TWIN:' "$f")
    b=$(grep -vF '# TWIN:' "$partner")
    if [ "$a" != "$b" ]; then printf 'twin %s %s\n' "$f" "$partner"; bad=1; fi
  done < <(grep -rlF '# TWIN:' "$root" 2>/dev/null | sort)
  return $bad
}

# pc_handoff_refs <md_path> [plugins_root] — a bare `<plugin>:<name>` (a real plugin dir, not after `<`, fences included) naming no agent, skill or command there: prints "handoff <path> <token>".
# Resolution only: not whether the plugin is installed, nor a stale deferral to a host skill. Escape: `<!-- handoff-ok -->` on the line.
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_handoff_refs
pc_handoff_refs() {
  local f="$1" root="${2:-plugins}" bad=0 tok lhs rhs ln skiplines
  [ -f "$f" ] || return 0
  skiplines=" $(grep -nF '<!-- handoff-ok -->' "$f" 2>/dev/null | cut -d: -f1 | tr '\n' ' ')"
  while IFS= read -r ln; do
    [ -n "$ln" ] || continue
    tok="${ln#*:}"; ln="${ln%%:*}"
    case "$skiplines" in *" $ln "*) continue ;; esac
    lhs="${tok%%:*}"; rhs="${tok##*:}"
    [ -d "$root/$lhs" ] || continue
    [ -f "$root/$lhs/agents/$rhs.md" ] && continue
    [ -f "$root/$lhs/skills/$rhs/SKILL.md" ] && continue
    [ -f "$root/$lhs/commands/$rhs.md" ] && continue
    printf 'handoff %s %s\n' "$f" "$tok"
    bad=1
  # sort -u on the whole line: a (line, plugin) key would drop a second handoff sharing a prefix on one line.
  done < <(grep -nEo '(^|[^/`<[:alnum:]_-])[a-z][a-z0-9-]*:[a-z][a-z0-9-]*' "$f" 2>/dev/null \
    | sed -E 's/^([0-9]+):[^a-z]*/\1:/' | sort -u)
  return $bad
}

# pc_version_stamp <plugin_dir> — a plugin.json description claiming version leverage with no `> Last verified:` stamp in any skills/ .md: prints "unstamped <plugin>", returns 1.
# Presence only: whether the stamp is current is check-doc-staleness.sh's job; descriptions asserting no moving fact are not matched.
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_version_stamp
pc_version_stamp() {
  local pdir="$1" pj="$1/.claude-plugin/plugin.json" desc name
  [ -f "$pj" ] || return 0
  command -v jq >/dev/null 2>&1 || return 0
  name=$(jq -r '.name // empty' "$pj" 2>/dev/null)
  desc=$(jq -r '.description // empty' "$pj" 2>/dev/null)
  # Only phrases asserting a moving fact: `lockfile` stays out because lockfile discipline (semver) does not drift.
  printf '%s' "$desc" | grep -qiE 'version-aware|version leverage|version-leverage|as of [0-9]|version[- ]conditional|[0-9]+\.[0-9]+\+' || return 0
  # find, not a glob: an unmatched glob is a hard error under zsh, and a hook sources this file too.
  find "$pdir/skills" -type f -name '*.md' -exec grep -lq '^> Last verified:' {} + 2>/dev/null && return 0
  printf 'unstamped %s\n' "$name"
  return 1
}

# Lane checks read plugins/<name>/lane.tsv and plugins/<name>/parts/<part>/lane.tsv (format: .claude/skills/repo-gates/SKILL.md § Lanes) and gate what a plugin DECLARES, never what its artifacts do (agent-graded).
# Why, limits, history: rationale/derivations/scripts-lib.md § Lane declarations

# _pc_lane_files <plugins_root> — every lane.tsv of a plugin or of one of its parts, sorted. find, not a glob: an unmatched glob is a hard error under zsh, and a hook sources this file too.
_pc_lane_files() {
  { find "$1" -mindepth 2 -maxdepth 2 -name lane.tsv
    find "$1" -mindepth 4 -maxdepth 4 -path '*/parts/*/lane.tsv'; } 2>/dev/null | sort
}

# _pc_lane_rows <lane_tsv>… — "artifact<TAB>kind" per well-formed data row.
_pc_lane_rows() {
  local f
  for f in "$@"; do
    [ -f "$f" ] && awk -F'\t' '{ sub(/\r$/, "") } /^#/ { next } NF==6 { print $1 "\t" $2 }' "$f"
  done
  return 0
}

# _pc_mod_files <plugins_root> <plugin> — the hooks.json `modules` entry and every module it reaches through `from './…'` or `from '../…'` imports, one path per line.
# Misses an import with an extension, a dynamic import and an index file; a commented-out import counts. No jq: returns 1.
# Why, limits, history: rationale/derivations/scripts-lib.md § _pc_mod_file
_pc_mod_files() {
  local d="$1/$2/hooks"
  [ -f "$d/hooks.json" ] || return 1
  command -v jq >/dev/null 2>&1 || return 1
  jq -r '.modules | arrays | .[] | strings' "$d/hooks.json" 2>/dev/null | awk -v d="$d" '
    function norm(p) {
      while (match(p, /\/\.\//)) p = substr(p, 1, RSTART) substr(p, RSTART + RLENGTH)
      while (match(p, /[^\/]+\/\.\.\//)) p = substr(p, 1, RSTART - 1) substr(p, RSTART + RLENGTH)
      return p
    }
    function add(p,   l, got) {
      if (p in seen) return 1
      got = (getline l < p); close(p)
      if (got < 0) return 0
      seen[p] = 1; q[++n] = p
      return 1
    }
    BEGIN { nx = split("ts tsx mts cts js mjs", X, " ") }
    { add(norm(d "/" $0)) }
    END {
      for (i = 1; i <= n; i++) {
        dir = q[i]; sub(/[^\/]*$/, "", dir)
        while ((getline line < q[i]) > 0)
          if (match(line, /from ["\047]\.\.?\/[^"\047]+["\047]/)) {
            p = norm(dir substr(line, RSTART + 6, RLENGTH - 7))
            for (x = 1; x <= nx; x++) if (add(p "." X[x])) break
          }
        close(q[i])
        print q[i]
      }
    }'
}

# _pc_mod_file <plugins_root> <plugin> <name> [home] — prints the first module _pc_mod_files reaches that is named <name>.<ts|tsx|mts|cts|js|mjs>, under <home>/ when given; none: returns 1.
_pc_mod_file() {
  local f b
  while IFS= read -r f; do
    b=${f##*/}
    [ "${b%.*}" = "$3" ] || continue
    case "$f" in "${4:-}"*) printf '%s\n' "$f"; return 0 ;; esac
  done < <(_pc_mod_files "$1" "$2")
  return 1
}

# _pc_lane_hook <plugin_dir> <name> [part_dir] — true when <part_dir>, or with none the plugin or any of its parts, ships hooks/<name>.sh.
_pc_lane_hook() {
  if [ -n "${3:-}" ]; then [ -f "$3/hooks/$2.sh" ]; return; fi
  [ -f "$1/hooks/$2.sh" ] || [ -n "$(find "$1/parts" -mindepth 3 -maxdepth 3 -path "*/hooks/$2.sh" 2>/dev/null)" ]
}

# _pc_lane_resolves <plugins_root> <plugin:name> <kind|any> [part_dir]
# True when the token names a real artifact of the declared kind; a hook or mod must lie in <part_dir> when given, since two parts may ship one hook name.
# A `mod` resolves through _pc_mod_file, so a feature file the entry never imports does not.
_pc_lane_resolves() {
  local root="$1" tok="$2" kind="${3:-any}" part="${4:-}" p n
  case "$tok" in *:*) ;; *) return 1 ;; esac
  p="${tok%%:*}"; n="${tok##*:}"
  [ -n "$p" ] && [ -n "$n" ] || return 1
  case "$kind" in
    agent)   [ -f "$root/$p/agents/$n.md" ] ;;
    command) [ -f "$root/$p/commands/$n.md" ] ;;
    skill)   [ -f "$root/$p/skills/$n/SKILL.md" ] ;;
    hook)    _pc_lane_hook "$root/$p" "$n" "$part" ;;
    mod)     _pc_mod_file "$root" "$p" "$n" "${part:+$part/}" >/dev/null ;;
    *)       [ -f "$root/$p/agents/$n.md" ] || [ -f "$root/$p/commands/$n.md" ] \
             || [ -f "$root/$p/skills/$n/SKILL.md" ] || _pc_lane_hook "$root/$p" "$n" \
             || _pc_mod_file "$root" "$p" "$n" >/dev/null ;;
  esac
}

# pc_lanes_schema <lane_tsv> — a row without 6 tab fields, an unknown kind or phase, an empty owns or definite_trigger, or a repeated artifact+owns: prints "lane-schema <file>:<line> <reason>".
# Shape only: whether the phase, owns or trigger is true is agent-graded.
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_lanes_schema
pc_lanes_schema() {
  local f="$1"
  [ -f "$f" ] || return 0
  awk -F'\t' -v file="$f" '
    { sub(/\r$/, "") }
    /^#/ { next }
    /^[[:space:]]*$/ { next }
    {
      if (NF != 6) {
        printf "lane-schema %s:%d %d fields (want 6)\n", file, FNR, NF; bad=1; next
      }
      if ($2 !~ /^(command|hook|agent|skill|mod)$/) {
        printf "lane-schema %s:%d unknown kind %s\n", file, FNR, $2; bad=1
      }
      if ($3 !~ /^(understand|shape|decide|plan|build|verify|review|ship|any)$/) {
        printf "lane-schema %s:%d unknown phase %s\n", file, FNR, $3; bad=1
      }
      if ($4 ~ /^[[:space:]]*$/) {
        printf "lane-schema %s:%d empty owns\n", file, FNR; bad=1
      }
      if ($5 ~ /^[[:space:]]*$/) {
        printf "lane-schema %s:%d empty definite_trigger\n", file, FNR; bad=1
      }
      k = $1 SUBSEP $4
      if (k in seen) {
        printf "lane-schema %s:%d duplicate artifact+owns %s %s\n", file, FNR, $1, $4; bad=1
      }
      seen[k] = 1
    }
    END { exit bad+0 }' "$f"
}

# pc_lanes_authority <lane_tsv> — a row declaring an artifact outside its own plugin, or not plugin:name shaped: prints "lane-authority <file>:<line> <artifact> not owned by <plugin>".
# Blessing comments are not checked: a blessing names two parties and may sit in either file.
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_lanes_authority
pc_lanes_authority() {
  local f="$1" plug
  [ -f "$f" ] || return 0
  plug=$(dirname "$f")
  case "${plug%/*}" in */parts) plug=${plug%/parts/*} ;; esac
  plug=${plug##*/}
  awk -F'\t' -v file="$f" -v plug="$plug" '
    { sub(/\r$/, "") }
    /^#/ { next }
    /^[[:space:]]*$/ { next }
    NF != 6 { next }
    {
      lhs = $1; sub(/:.*$/, "", lhs)
      if ($1 !~ /^[a-z0-9-]+:[a-z0-9._-]+$/ || lhs != plug) {
        printf "lane-authority %s:%d %s not owned by %s\n", file, FNR, $1, plug; bad=1
      }
    }
    END { exit bad+0 }' "$f"
}

# pc_lanes_resolve <lane_tsv> [plugins_root] — an artifact missing as its declared kind, or a yields_to token naming nothing: prints "lane-resolve <file>:<line> …", returns 1.
# Existence only: whether a yields_to edge is honoured at runtime is agent-graded.
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_lanes_resolve
pc_lanes_resolve() {
  local f="$1" root="${2:-plugins}" bad=0 lineno=0 art kind ph owns trig yields tok part=""
  [ -f "$f" ] || return 0
  case "$f" in */parts/*/lane.tsv) part=${f%/lane.tsv} ;; esac
  while IFS=$'\t' read -r art kind ph owns trig yields || [ -n "$art" ]; do
    lineno=$((lineno + 1))
    case "$art" in '#'*|'') continue ;; esac
    _pc_lane_resolves "$root" "$art" "$kind" "$part" \
      || { printf 'lane-resolve %s:%d %s names no %s in the tree\n' "$f" "$lineno" "$art" "$kind"; bad=1; }
    case "$yields" in ''|'-') continue ;; esac
    for tok in $(printf '%s' "$yields" | tr ',' ' '); do
      _pc_lane_resolves "$root" "$tok" any \
        || { printf 'lane-resolve %s:%d yields_to %s resolves to nothing\n' "$f" "$lineno" "$tok"; bad=1; }
    done
  done < "$f"
  return $bad
}

# pc_lanes_territory <lane_tsv>… — two rows in any files sharing owns + phase, with no yields_to edge and no `# lane-cofire-ok: <a> <b>` anywhere: prints "lane-territory <owns> <phase> <a> <b>".
# A string compare: two nouns for one job, or one noun in two phases, pass (pc_lanes_adjacency; agent-graded).
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_lanes_territory
pc_lanes_territory() {
  local f had=0
  for f in "$@"; do [ -f "$f" ] && had=1; done
  [ "$had" -eq 1 ] || return 0
  awk -F'\t' '
    function yields(list, target,   m, parts, k) {
      if (list == "" || list == "-") return 0
      m = split(list, parts, ",")
      for (k = 1; k <= m; k++) {
        gsub(/^[[:space:]]+|[[:space:]]+$/, "", parts[k])
        if (parts[k] == target) return 1
      }
      return 0
    }
    { sub(/\r$/, "") }
    /^#[[:space:]]*lane-cofire-ok:/ {
      line = $0
      sub(/^#[[:space:]]*lane-cofire-ok:[[:space:]]*/, "", line)
      n = split(line, t, /[[:space:]]+/)
      if (n >= 2) { ok[t[1] SUBSEP t[2]] = 1; ok[t[2] SUBSEP t[1]] = 1 }
      next
    }
    /^#/ { next }
    NF != 6 { next }
    { i = ++cnt; A[i] = $1; K[i] = $2; PH[i] = $3; OW[i] = $4; Y[i] = $6; F[i] = FILENAME }
    END {
      bad = 0
      for (i = 1; i <= cnt; i++)
        for (j = i + 1; j <= cnt; j++) {
          if (OW[i] != OW[j] || PH[i] != PH[j]) continue
          # Two parts of one plugin may each ship a hook of the same name.
          if (A[i] == A[j] && (F[i] == F[j] || K[i] !~ /^(hook|mod)$/)) continue
          if (yields(Y[i], A[j]) || yields(Y[j], A[i])) continue
          if (ok[A[i] SUBSEP A[j]]) continue
          printf "lane-territory %s %s %s %s\n", OW[i], PH[i], A[i], A[j]
          bad = 1
        }
      exit bad
    }' "$@"
}

# pc_lanes_adjacency [plugins_root] [rules_tsv] [min=3] — min+ lane artifacts on one file shape in one phase with unresolved pairs: prints "lane-adjacency <shape> <phase> <artifact>…".
# Shapes come from rules.tsv globs and agents' bestpractices-skill; misses commands, content rows, rowless artifacts, agents naming no skill, and whether a crowd is wrong.
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_lanes_adjacency
pc_lanes_adjacency() {
  local root="${1:-plugins}" rules="${2:-}" min="${3:-3}" out lanes agents f
  [ -n "$rules" ] || rules="$root/ccm-guard/parts/skill-router/rules.tsv"
  [ -f "$rules" ] || return 0
  lanes=$(_pc_lane_files "$root")
  [ -n "$lanes" ] || return 0
  agents=$(find "$root" -maxdepth 3 -type f -path '*/agents/*.md' 2>/dev/null | sort)
  # Positional args, not word splitting: zsh does not split unquoted parameters.
  set -- "$rules"
  while IFS= read -r f; do
    [ -n "$f" ] && set -- "$@" "$f"
  done <<EOF_LANE_ADJ_FILES
$lanes
$agents
EOF_LANE_ADJ_FILES
  out=$(awk -F'\t' -v min="$min" -v rules="$rules" '
    function trim(s) { gsub(/^[[:space:]]+|[[:space:]]+$/, "", s); return s }
    function yields(list, target,   m, parts, k) {
      if (list == "" || list == "-") return 0
      m = split(list, parts, ",")
      for (k = 1; k <= m; k++) if (trim(parts[k]) == target) return 1
      return 0
    }
    function declares(list, art,   m, parts, k, sn) {
      sn = art; sub(/^[^:]*:/, "", sn)
      m = split(list, parts, ",")
      for (k = 1; k <= m; k++) if (trim(parts[k]) == sn) return 1
      return 0
    }
    function resolved(ck, a, b,   ia, ib) {
      ia = IDX[ck SUBSEP a]; ib = IDX[ck SUBSEP b]
      if (yields(Y[ia], b) || yields(Y[ib], a)) return 1
      if ((a SUBSEP b) in OK) return 1
      if (K[ia] == "agent" && K[ib] == "skill" && declares(BP[a], b)) return 1
      if (K[ib] == "agent" && K[ia] == "skill" && declares(BP[b], a)) return 1
      return 0
    }
    FILENAME == rules {
      sub(/\r$/, "")
      if ($0 ~ /^#/ || NF < 4 || $1 != "glob") next
      art = $4 ":" $3
      if (!((art SUBSEP $2) in aseen)) { aseen[art SUBSEP $2] = 1; ASH[art] = ASH[art] " " $2 }
      if (!(($3 SUBSEP $2) in sseen)) { sseen[$3 SUBSEP $2] = 1; SSH[$3] = SSH[$3] " " $2 }
      next
    }
    FILENAME ~ /lane\.tsv$/ {
      sub(/\r$/, "")
      if ($0 ~ /^#[[:space:]]*lane-cofire-ok:/) {
        line = $0
        sub(/^#[[:space:]]*lane-cofire-ok:[[:space:]]*/, "", line)
        n = split(line, t, /[[:space:]]+/)
        if (n >= 2) { OK[t[1] SUBSEP t[2]] = 1; OK[t[2] SUBSEP t[1]] = 1 }
        next
      }
      if ($0 ~ /^#/ || NF != 6) next
      i = ++rows; A[i] = $1; K[i] = $2; P[i] = $3; Y[i] = $6
      next
    }
    {
      # an agent markdown file: read bestpractices-skill from the FRONTMATTER only
      if (FNR == 1) { fm = ($0 ~ /^---[[:space:]]*$/); next }
      if (!fm) next
      if ($0 ~ /^---[[:space:]]*$/) { fm = 0; next }
      if ($0 !~ /^bestpractices-skill:/) next
      line = $0; sub(/^bestpractices-skill:[[:space:]]*/, "", line)
      n = split(FILENAME, seg, "/")
      key = seg[n-2] ":" seg[n]; sub(/\.md$/, "", key)
      BP[key] = line
    }
    END {
      for (i = 1; i <= rows; i++) {
        shapes = ""
        if (K[i] == "skill") shapes = ASH[A[i]]
        else if (K[i] == "agent") {
          m = split(BP[A[i]], bs, ",")
          for (j = 1; j <= m; j++) { s = trim(bs[j]); if (s != "") shapes = shapes " " SSH[s] }
        }
        if (trim(shapes) == "") continue
        n = split(shapes, sh, /[[:space:]]+/)
        for (j = 1; j <= n; j++) {
          if (sh[j] == "") continue
          ck = P[i] SUBSEP sh[j]
          if ((ck SUBSEP A[i]) in mseen) continue
          mseen[ck SUBSEP A[i]] = 1
          MEM[ck] = MEM[ck] " " A[i]
          IDX[ck SUBSEP A[i]] = i
          SHAPE[ck] = sh[j]; PH[ck] = P[i]
        }
      }
      for (ck in MEM) {
        c = 0; delete M
        n = split(MEM[ck], mm, /[[:space:]]+/)
        for (x = 1; x <= n; x++) if (mm[x] != "") M[++c] = mm[x]
        if (c < min) continue
        delete keep
        for (x = 1; x <= c; x++)
          for (y = x + 1; y <= c; y++) {
            if (resolved(ck, M[x], M[y])) continue
            keep[M[x]] = 1; keep[M[y]] = 1
          }
        nk = 0; delete L
        for (k in keep) L[++nk] = k
        if (nk < min) continue
        for (x = 2; x <= nk; x++) {
          v = L[x]; y = x - 1
          while (y >= 1 && L[y] > v) { L[y+1] = L[y]; y-- }
          L[y+1] = v
        }
        line = "lane-adjacency " SHAPE[ck] " " PH[ck]
        for (x = 1; x <= nk; x++) line = line " " L[x]
        print line
      }
    }' "$@" | sort)
  [ -n "$out" ] || return 0
  printf '%s\n' "$out"
  return 1
}

# pc_lanes_coverage [plugins_root] — an agent, a UserPromptSubmit/Stop hook, a deny-capable Pre/PostToolUse hook or a hook-registering mod file with no own lane row (a hook's or mod's: in its part's lane.tsv): "lane-missing …".
# Commands and skills draw only "lane-warn …". Misses hooks invoked another way and rows naming the wrong phase or territory; a mod `on(` in a comment over-reports.
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_lanes_coverage
pc_lanes_coverage() {
  local root="${1:-plugins}" bad=0 d p rows own a n hj cmd TAB NL
  TAB=$(printf '\t'); NL='
'
  # find, not a glob: an unmatched glob is a hard error under zsh, and a hook sources this file too.
  while IFS= read -r d; do
    [ -n "$d" ] || continue
    p=$(basename "$d")
    rows=$(while IFS= read -r a; do _pc_lane_rows "$a"; done < <(find "$d" -maxdepth 3 \( -path "$d/lane.tsv" -o -path "$d/parts/*/lane.tsv" \) 2>/dev/null))
    while IFS= read -r a; do
      [ -n "$a" ] || continue
      n=$(basename "$a" .md)
      case "$NL$rows$NL" in
        *"$NL$p:$n${TAB}agent$NL"*) ;;
        *) printf 'lane-missing agent %s:%s\n' "$p" "$n"; bad=1 ;;
      esac
    done < <(find "$d/agents" -maxdepth 1 -type f -name '*.md' 2>/dev/null | sort)
    hj="$d/hooks/hooks.json"
    if [ -f "$hj" ] && command -v jq >/dev/null 2>&1; then
      while IFS= read -r cmd; do
        cmd=$(_pc_hook_script "$cmd" "$d")
        case "$cmd" in "$d"/hooks/*.sh|"$d"/parts/*/hooks/*.sh) ;; *) continue ;; esac
        n=$(basename "$cmd" .sh)
        own=$(_pc_lane_rows "$(_pc_home "$d" "$cmd")/lane.tsv")
        case "$NL$own$NL" in
          *"$NL$p:$n${TAB}hook$NL"*) ;;
          *) printf 'lane-missing hook %s:%s\n' "$p" "$n"; bad=1 ;;
        esac
      done < <(jq -r '.hooks // {} | to_entries[]
                      | select(.key=="UserPromptSubmit" or .key=="Stop")
                      | (.value[].hooks[].command // empty) | gsub("\""; "")' "$hj" 2>/dev/null | sort -u)
      # Deny-capable Pre/PostToolUse hooks too: permissionDecision or a bare exit 2 in the text (grep, not parse: over-reports, the cheap way).
      while IFS= read -r cmd; do
        cmd=$(_pc_hook_script "$cmd" "$d")
        case "$cmd" in "$d"/hooks/*.sh|"$d"/parts/*/hooks/*.sh) ;; *) continue ;; esac
        n=$(basename "$cmd" .sh)
        [ -f "$cmd" ] || continue
        grep -qE 'permissionDecision|^[[:space:]]*exit 2([[:space:]]|$)' "$cmd" 2>/dev/null || continue
        own=$(_pc_lane_rows "$(_pc_home "$d" "$cmd")/lane.tsv")
        case "$NL$own$NL" in
          *"$NL$p:$n${TAB}hook$NL"*) ;;
          *) printf 'lane-missing hook %s:%s (returns a permissionDecision)\n' "$p" "$n"; bad=1 ;;
        esac
      done < <(jq -r '.hooks // {} | to_entries[]
                      | select(.key=="PreToolUse" or .key=="PostToolUse")
                      | (.value[].hooks[].command // empty) | gsub("\""; "")' "$hj" 2>/dev/null | sort -u)
      while IFS= read -r a; do
        n=${a##*/}; n=${n%.*}
        [ "$n" != cc-kit ] || continue
        grep -qE '(^|[^[:alnum:]_$.])on\(|registerSuggestion\(' "$a" 2>/dev/null || continue
        own=$(_pc_lane_rows "$(_pc_home "$d" "$a")/lane.tsv")
        case "$NL$own$NL" in
          *"$NL$p:$n${TAB}mod$NL"*) ;;
          *) printf 'lane-missing lane-uncovered-mod %s:%s\n' "$p" "$n"; bad=1 ;;
        esac
      done < <(_pc_mod_files "$root" "$p" | sort -u)
    fi
    while IFS= read -r a; do
      [ -n "$a" ] || continue
      n=$(basename "$a" .md)
      case "$NL$rows$NL" in
        *"$NL$p:$n${TAB}command$NL"*) ;;
        *) printf 'lane-warn command %s:%s\n' "$p" "$n" ;;
      esac
    done < <(find "$d/commands" -maxdepth 1 -type f -name '*.md' 2>/dev/null | sort)
    while IFS= read -r a; do
      [ -n "$a" ] || continue
      n=$(basename "$(dirname "$a")")
      case "$NL$rows$NL" in
        *"$NL$p:$n${TAB}skill$NL"*) ;;
        *) printf 'lane-warn skill %s:%s\n' "$p" "$n" ;;
      esac
    done < <(find "$d/skills" -maxdepth 2 -type f -name 'SKILL.md' 2>/dev/null | sort)
  done < <(find "$root" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | sort)
  return $bad
}

# pc_dispatch_binding <md_path> [plugins_root] — an `agent(<args>)` sample naming a shipped agent (own plugin bare, else plugin:agent) with no `agentType`: prints "dispatch <path> <agent>".
# Code samples only: not runtime orchestration or Workflow scripts composed on the fly (agent-graded). Escape: `<!-- dispatch-ok -->` for the generic subagent.
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_dispatch_binding
pc_dispatch_binding() {
  local f="$1" root="${2:-plugins}" bad=0 plug a n tok lhs rhs
  [ -f "$f" ] || return 0
  grep -qE 'agent\([^)]' "$f" || return 0          # guard 1: a call, not a mention
  grep -qF '<!-- dispatch-ok -->' "$f" && return 0
  grep -qF 'agentType' "$f" && return 0

  plug=${f#"$root"/}; plug=${plug%%/*}
  if [ -d "$root/$plug/agents" ]; then
    for a in "$root/$plug/agents"/*.md; do
      [ -f "$a" ] || continue
      n=$(basename "$a" .md)
      grep -qE "\`$n\`|\`$plug:$n\`|\[$plug:$n\]" "$f" || continue
      printf 'dispatch %s %s\n' "$f" "$plug:$n"; bad=1
    done
  fi
  for tok in $(grep -oE '`[a-z0-9-]+:[a-z0-9-]+`|\[[a-z0-9-]+:[a-z0-9-]+\]' "$f" 2>/dev/null \
                 | tr -d '`[]' | sort -u); do
    lhs=${tok%%:*}; rhs=${tok#*:}
    [ "$lhs" = "$plug" ] && continue              # already covered by the own-plugin pass
    [ -f "$root/$lhs/agents/$rhs.md" ] || continue
    printf 'dispatch %s %s\n' "$f" "$tok"; bad=1
  done
  return $bad
}

# pc_phase_guard <plugins_root> — a Prompt/Stop/Pre/PostToolUse hook or mod file whose lane names a phase other than `any` and never names .cc-artifacts/cc-phase/ or the legacy .claude/cc-phase/ (the per-session sentinels): "phase-unguarded|phase-guard-mod …".
# Proves the read, not that every branch honours the verdict (agent-graded); rowless artifacts are pc_lanes_coverage's, unresolved mod rows pc_lanes_resolve's.
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_phase_guard
pc_phase_guard() {
  local root="${1:-plugins}" bad=0 hj d p sh rel lane_phase art mf
  command -v jq >/dev/null 2>&1 || return 0
  while IFS= read -r hj; do
    [ -n "$hj" ] || continue
    d=$(dirname "$(dirname "$hj")"); p=$(basename "$d")
    while IFS= read -r sh; do
      [ -n "$sh" ] || continue
      sh=$(_pc_hook_script "$sh" "$d")
      [ -f "$sh" ] || continue
      rel=$(basename "$sh")
      grep -qF -e '.cc-artifacts/cc-phase/' -e '.claude/cc-phase/' "$sh" 2>/dev/null && continue
      # A lane phase of `any` declares a guard that must fire in every phase; a hook with no row is pc_lanes_coverage's.
      lane_phase=$(awk -F'\t' -v a="$p:${rel%.sh}" '$1==a {print $3; exit}' \
                    "$(_pc_home "$d" "$sh")/lane.tsv" 2>/dev/null)
      [ -z "$lane_phase" ] && continue
      [ "$lane_phase" = any ] && continue
      printf 'phase-unguarded %s:%s\n' "$p" "$rel"
      bad=1
    done <<EOF
$(jq -r '((.hooks.UserPromptSubmit // []) + (.hooks.Stop // [])
          + (.hooks.PreToolUse // []) + (.hooks.PostToolUse // []))
         | .[]? | .hooks[]? | select(.type=="command") | .command | gsub("\""; "")' "$hj" 2>/dev/null | sort -u)
EOF
  done <<EOF
$(find "$root" -mindepth 3 -maxdepth 3 -name hooks.json -print 2>/dev/null | sort)
EOF
  while IFS= read -r art; do
    [ -n "$art" ] || continue
    mf=$(_pc_mod_file "$root" "${art%%:*}" "${art##*:}") || continue
    case "${mf##*/}" in
      cc-kit.*) ;;
      *) grep -qF -e 'liveSentinel(' -e 'registerSuggestion(' -e '.cc-artifacts/cc-phase/' -e '.claude/cc-phase/' "$mf" 2>/dev/null \
           && continue ;;
    esac
    printf 'phase-guard-mod %s\n' "$art"
    bad=1
  done <<EOF
$(_pc_lane_files "$root" | while IFS= read -r art; do awk -F'\t' '
    { sub(/\r$/, "") } /^#/ { next } NF==6 && $2=="mod" && $3!="any" { print $1 }' "$art"; done | sort -u)
EOF
  return $bad
}

# pc_context_key <plugins_root> — a hook on an event that fires inside subagents whose comments promise one state per context ("per context", "keyed on the context", "a subagent has its own") and that reads neither agent_id nor agent_transcript_path: prints "context-keyed-on-session <plugin>:<script>:<line>", returns 1.
# Inside a subagent transcript_path and session_id are the main session's; only agent_id tells contexts apart. Reads comment wording: an unworded intent, or agent_id read for another use, passes. Escape: `# context-key-ok: <why>` when one per session is meant.
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_context_key
pc_context_key() {
  local root="${1:-plugins}" bad=0 hj d p sh line
  command -v jq >/dev/null 2>&1 || return 0
  while IFS= read -r hj; do
    [ -n "$hj" ] || continue
    d=$(dirname "$(dirname "$hj")"); p=$(basename "$d")
    while IFS= read -r sh; do
      [ -n "$sh" ] || continue
      sh=$(_pc_hook_script "$sh" "$d")
      [ -f "$sh" ] || continue
      grep -qE 'agent_id|agent_transcript_path|context-key-ok:' "$sh" 2>/dev/null && continue
      line=$(grep -niE '#.*(per[- ](context|subagent)|keyed on the context|subagent (has|gets) its own)' "$sh" 2>/dev/null | head -n 1 | cut -d: -f1)
      [ -n "$line" ] || continue
      printf 'context-keyed-on-session %s:%s:%s\n' "$p" "$(basename "$sh")" "$line"
      bad=1
    done <<EOF
$(jq -r '(.hooks // {}) | objects | to_entries[] | select(.key | test("^(PreToolUse|PostToolUse|PostToolUseFailure|PermissionRequest|SubagentStart|SubagentStop)$")) | .value[]? | .hooks[]? | select(.type=="command") | .command | gsub("\""; "")' "$hj" 2>/dev/null | sort -u)
EOF
  done <<EOF
$(find "$root" -mindepth 3 -maxdepth 3 -name hooks.json -print 2>/dev/null | sort)
EOF
  return $bad
}

# pc_marker_key [plugins_root] — any registered hook building a path from an unhashed transcript_path key, tainted through assignments: prints "marker-key-unhashed <plugin>:<script>:<line>".
# Passes cksum/shasum/md5, a slash strip, or mkdir -p "$(dirname …)" within 3 lines; misses printf into variables, arrays, eval. Escape: `# marker-key-ok: <why>`.
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_marker_key
pc_marker_key() {
  local root="${1:-plugins}" bad=0 hj d p sh rel v line no body seeds tainted round newly

  # Taint, not one syntax: seed from the jq read, propagate through assignments; a hash or a slash strip clears it.
  _mk_tainted() { # $1 file -> tainted var names
    local f=$1 seeds tainted round newly v
    seeds=$(grep -oE '^[[:space:]]*[A-Za-z_][A-Za-z0-9_]*=[^=]*jq[^;]*transcript_path' "$f" 2>/dev/null \
             | sed -E 's/^[[:space:]]*([A-Za-z_][A-Za-z0-9_]*)=.*/\1/' | sort -u)
    tainted="$seeds"
    for round in 1 2; do
      newly=""
      for v in $tainted; do
        # Assigned from a tainted var inherits the taint, unless that line hashes it or strips its slashes.
        newly="$newly $(grep -E "^[[:space:]]*[A-Za-z_][A-Za-z0-9_]*=.*\\\$\{?$v\}?" "$f" 2>/dev/null \
          | grep -vE 'cksum|shasum|md5|sha1sum' \
          | grep -vE "\\\$\{$v//" \
          | sed -E 's/^[[:space:]]*([A-Za-z_][A-Za-z0-9_]*)=.*/\1/')"
      done
      tainted=$(printf '%s %s' "$tainted" "$newly" | tr ' ' '\n' | grep -v '^$' | sort -u | tr '\n' ' ')
    done
    printf '%s' "$tainted"
  }

  command -v jq >/dev/null 2>&1 || return 0
  while IFS= read -r hj; do
    [ -n "$hj" ] || continue
    d=$(dirname "$(dirname "$hj")"); p=$(basename "$d")
    while IFS= read -r sh; do
      [ -n "$sh" ] || continue
      sh=$(_pc_hook_script "$sh" "$d")
      [ -f "$sh" ] || continue
      rel=$(basename "$sh")
      grep -q 'marker-key-ok:' "$sh" 2>/dev/null && continue

      for v in $(_mk_tainted "$sh"); do
        [ -n "$v" ] || continue
        # Path-shaped: the right-hand side must contain a slash.
        while IFS=: read -r no body; do
          [ -n "$no" ] || continue
          printf '%s' "$body" | grep -qE '(cksum|shasum|md5|sha1sum)' && continue
          printf '%s' "$body" | grep -qE "\\\$\{$v//" && continue
          sed -n "$((no + 1)),$((no + 3))p" "$sh" 2>/dev/null \
            | grep -qE 'mkdir[[:space:]]+-p[[:space:]]+"\$\(dirname' && continue
          printf 'marker-key-unhashed %s:%s:%s\n' "$p" "$rel" "$no"
          bad=1
        done <<EOF
$(grep -nE "^[[:space:]]*[A-Za-z_][A-Za-z0-9_]*=[\"']?[^\"']*/[^\"']*\\\$\{?$v\}?|^[[:space:]]*printf[[:space:]]+-v[[:space:]]+[A-Za-z_][A-Za-z0-9_]*[^|]*/[^|]*\\\$\{?$v\}?" "$sh" 2>/dev/null)
EOF
      done
    done <<EOF
$(jq -r '.hooks // {} | to_entries[] | .value[]? | .hooks[]? | select(.type=="command") | .command | gsub("\""; "")' "$hj" 2>/dev/null | sort -u)
EOF
  done <<EOF
$(find "$root" -mindepth 3 -maxdepth 3 -name hooks.json -print 2>/dev/null | sort)
EOF
  unset -f _mk_tainted
  return $bad
}

# pc_source_of_truth [plugins_root] — a SKILL.md naming references/<f>.md as SOURCE OF TRUTH and carrying a figure (KB|MB|ms|fps, unit adjacent) that file lacks: prints "source-of-truth …".
# Misses prose that contradicts without a number, px, spaced units, bare integers; a figure spaced only on the reference side false-fails.
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_source_of_truth
pc_source_of_truth() {
  local root="${1:-plugins}" bad=0 f dir ref refpath body figs missing

  while IFS= read -r f; do
    [ -f "$f" ] || continue
    grep -q 'SOURCE OF TRUTH' "$f" 2>/dev/null || continue
    dir=$(dirname "$f")
    # the reference named on (or just before) the SOURCE OF TRUTH line
    ref=$(grep -B1 -A0 'SOURCE OF TRUTH' "$f" 2>/dev/null           | grep -oE 'references/[A-Za-z0-9._-]+\.md' | head -1)
    [ -n "$ref" ] || continue
    refpath="$dir/$ref"
    [ -f "$refpath" ] || { printf 'source-of-truth %s names %s which does not exist\n' "$f" "$ref"; bad=1; continue; }

    body=$(awk '/^---$/{c++; next} c>=2' "$f" 2>/dev/null)
    # LC_ALL=C on sort AND comm: UTF-8 collations can disagree on "2.6KB" and report a false FAIL.
    figs=$(printf '%s' "$body" | grep -oE '[0-9]+(\.[0-9]+)?(KB|MB|ms|fps)' | LC_ALL=C sort -u)
    [ -n "$figs" ] || continue
    missing=$(LC_ALL=C comm -23 <(printf '%s\n' "$figs") \
                       <(grep -oE '[0-9]+(\.[0-9]+)?(KB|MB|ms|fps)' "$refpath" 2>/dev/null | LC_ALL=C sort -u))
    if [ -n "$missing" ]; then
      printf 'source-of-truth %s carries figures absent from its declared source %s: %s\n' \
        "$f" "$ref" "$(printf '%s' "$missing" | tr '\n' ' ')"
      bad=1
    fi
  done < <(find "$root" -path '*/skills/*/SKILL.md' -type f 2>/dev/null | sort)

  return "$bad"
}

# pc_false_standing [plugins_root] — a SKILL.md engaging pc_source_of_truth (marker + existing reference) that denies being gated in that paragraph: prints "false-standing …", returns 1.
# DENIALS is a fixed phrase list; a list or table is one paragraph, so a neighbour's row trips it (escape `<!-- false-standing-ok: <why> -->`). No other check is paired.
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_false_standing
pc_false_standing() {
  local root="${1:-plugins}" bad=0 f dir body ref refpath hit
  local DENIALS='no gate (checks|reads|enforces)|nothing (checks|enforces|gates) (it|this|that|the two|them)|the mirror is manual and no gate|not (gated|enforced|checked) by (any|a) (script|gate)'

  while IFS= read -r f; do
    [ -f "$f" ] || continue
    # pc_source_of_truth's own preconditions, in its order; case-sensitive like its plain grep -q.
    grep -q 'SOURCE OF TRUTH' "$f" 2>/dev/null || continue
    dir=$(dirname "$f")
    ref=$(grep -B1 -A0 'SOURCE OF TRUTH' "$f" 2>/dev/null \
          | grep -oE 'references/[A-Za-z0-9._-]+\.md' | head -1)
    [ -n "$ref" ] || continue
    refpath="$dir/$ref"
    [ -f "$refpath" ] || continue

    body=$(awk '/^---$/{c++; next} c>=2' "$f" 2>/dev/null)
    # tolower(), not gawk-only IGNORECASE; each paragraph is judged alone, so a blessed one cannot hide a later denial.
    hit=$(printf '%s' "$body" | awk -v deny="$DENIALS" '
      BEGIN { RS = "" }
      /SOURCE OF TRUTH/ && tolower($0) ~ tolower(deny) &&
        index($0, "<!-- false-standing-ok:") == 0 { print; exit }
    ')
    [ -n "$hit" ] || continue

    printf 'false-standing %s engages pc_source_of_truth (marker + %s) and denies being gated in the same paragraph\n' "$f" "$ref"
    bad=1
  done < <(find "$root" -path '*/skills/*/SKILL.md' -type f 2>/dev/null | sort)

  return "$bad"
}

# pc_harness_payload [repo_root] — a harness in scripts/smoke/, tests/ or a scripts/__tests__/ that builds a payload for a hook reading transcript_path and never sends it: prints "harness-payload-fallback-only <harness>:<hook>".
# String presence only, not a meaningful case; misses hooks reached through paths it cannot resolve. Escape: `# harness-payload-ok: <why>`.
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_harness_payload
pc_harness_payload() {
  local root="${1:-.}" bad=0 f plug h hooks b

  _hp_hooks() { # $1 harness -> hook paths it exercises
    local f=${1#"$root"/} own="" out b p
    case "$f" in
      plugins/*/*) own=${f#plugins/}; own=$root/plugins/${own%%/*} ;;
      tests/*/*/*) p=${f#tests/}; b=${p#*/}; own=$root/plugins/${p%%/*}/parts/${b%%/*} ;;
    esac
    f=$1
    out=$(grep -ohE 'plugins/([a-z0-9-]+/parts/)?[a-z0-9-]+/hooks/[a-z0-9_-]+\.sh' "$f" 2>/dev/null | sort -u | while IFS= read -r p; do
      p=${p#plugins/}
      # The harnesses under tests/ see each part as plugins/<part> too (scripts/plugin-tests.sh).
      if [ -f "$root/plugins/$p" ]; then printf '%s\n' "$root/plugins/$p"; else ls "$root"/plugins/*/parts/"$p" 2>/dev/null; fi
    done)
    # hooks/x.sh anywhere, also after a slash, so a hook reached through "$1/hooks/x.sh" is seen.
    for b in $(grep -ohE 'hooks/[a-z0-9_-]+\.sh' "$f" 2>/dev/null | sort -u); do
      if [ -n "$own" ] && [ -f "$own/$b" ]; then out="$out
$own/$b"
      else
        # A bare hooks/x.sh resolves elsewhere only when one plugin or part owns that name (remind.sh is in four) and the harness names
        # that owner: hooks/guard.sh alone is test data (a project's own hook path), not the database part's guard.sh.
        _cand=$(ls "$root"/plugins/*/"$b" "$root"/plugins/*/parts/*/"$b" 2>/dev/null)
        [ "$(printf '%s\n' "$_cand" | grep -c .)" -eq 1 ] && p=${_cand%/hooks/*} && grep -qw -- "${p##*/}" "$f" 2>/dev/null && out="$out
$_cand"
      fi
    done
    printf '%s\n' "$out" | sort -u | grep -v '^$'
  }

  while IFS= read -r f; do
    [ -n "$f" ] && [ -f "$f" ] || continue
    case "$f" in *canary.sh) continue ;; esac
    grep -q 'harness-payload-ok:' "$f" 2>/dev/null && continue
    grep -qE 'hook_event_name|"session_id"|session_id"?[:=]' "$f" 2>/dev/null || continue
    # A comment naming transcript_path exercises nothing: comment lines are stripped first.
    grep -vE '^[[:space:]]*#' "$f" 2>/dev/null | grep -q 'transcript_path' && continue
    while IFS= read -r h; do
      [ -n "$h" ] && [ -f "$h" ] || continue
      grep -q 'transcript_path' "$h" 2>/dev/null || continue
      printf 'harness-payload-fallback-only %s:%s\n' "${f#$root/}" "$(basename "$h")"
      bad=1
    done <<EOF
$(_hp_hooks "$f")
EOF
  done <<EOF
$(ls "$root"/scripts/smoke/*.sh "$root"/tests/*/*/*.test.sh "$root"/plugins/*/scripts/__tests__/*.test.sh 2>/dev/null)
EOF
  unset -f _hp_hooks
  return $bad
}

# pc_prime_coverage [plugins_root] — prime.sh priming a skill skill-map.md does not map (prime-unmapped <skill>), or a non-ASK map row it never primes (map-unprimed <skill>); a "(<name> guide)" cell maps <name>.
# Misses whether prime.sh's matcher agrees with the map's Signal column; only a reader or generation catches that. Escape: `# prime-ok: <skill>` in prime.sh.
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_prime_coverage
pc_prime_coverage() {
  local root="${1:-plugins}" bad=0 sk primed
  local prime="$root/ccm-guard/parts/skill-router/hooks/prime.sh"
  local map="$root/ccm-work/skills/coding-entry/references/skill-map.md"
  [ -f "$prime" ] || return 0
  [ -f "$map" ] || return 0
  primed=$(grep -oE '(^|[;&[:space:]])add [a-z0-9-]+' "$prime" 2>/dev/null | awk '{print $NF}' | sort -u)
  while IFS= read -r sk; do
    [ -n "$sk" ] || continue
    grep -qF -e ":$sk\`" -e "($sk guide)\`" "$map" 2>/dev/null && continue
    grep -qF "prime-ok: $sk" "$prime" 2>/dev/null && continue
    printf 'prime-unmapped %s\n' "$sk"
    bad=1
  done <<EOF
$primed
EOF
  while IFS= read -r sk; do
    [ -n "$sk" ] || continue
    printf '%s\n' "$primed" | grep -qxF "$sk" && continue
    grep -qF "prime-ok: $sk" "$prime" 2>/dev/null && continue
    printf 'map-unprimed %s\n' "$sk"
    bad=1
  done < <(grep -E '^\|' "$map" 2>/dev/null | grep -v 'the ASK' \
    | sed -nE -e 's/.*`[a-z0-9-]+:[a-z0-9-]+ \(([a-z0-9-]+) guide\)`.*/\1/p' -e 's/.*`[a-z0-9-]+:([a-z0-9-]+)`.*/\1/p' | sort -u)
  return $bad
}

# pc_plugin_dependencies [plugins_root] — a plugin.json with a `dependencies` key, any value: prints "plugin-dependencies <name> <deps…>", returns 1.
# Misses wrong or missing companion notices, silent runtime degradation, the key on a marketplace.json entry; re-measure the host before relaxing it.
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_plugin_dependencies
pc_plugin_dependencies() {
  local root="${1:-plugins}" bad=0 pj name deps
  for pj in "$root"/*/.claude-plugin/plugin.json; do
    [ -f "$pj" ] || continue
    jq -e 'has("dependencies")' "$pj" >/dev/null 2>&1 || continue
    name=$(jq -r '.name // empty' "$pj" 2>/dev/null)
    [ -n "$name" ] || name=$(basename "$(dirname "$(dirname "$pj")")")
    deps=$(jq -r '[.dependencies | if type == "array" then .[] | tostring elif type == "object" then keys[] else tostring end] | join(" ")' "$pj" 2>/dev/null)
    printf 'plugin-dependencies %s %s\n' "$name" "${deps:-(empty)}"
    bad=1
  done
  return $bad
}

# pc_renames_ledger [repo_root] — removed-plugins.tsv and marketplace.json `renames` disagree, a renamed key still listed, or a chain dangles or cycles: renames-<kind> lines, returns 1.
# Misses a wrong successor, retargeted or deleted history, duplicates that agree; the string "null" is refused as unreadable (the host reads it as a name).
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_renames_ledger
pc_renames_ledger() {
  local root="${1:-.}" mp tsv bad=0 rc
  mp="$root/.claude-plugin/marketplace.json"
  tsv="$root/scripts/removed-plugins.tsv"
  [ -f "$tsv" ] && [ -r "$tsv" ] || { printf 'renames-ledger-unreadable %s\n' "${tsv#$root/}"; bad=1; }
  jq -e 'type == "object" and (.plugins | type == "array") and all(.plugins[]; type == "object")
    and (.renames | type == "object") and all(.renames[]; . == null or (type == "string" and . != "null"))' "$mp" >/dev/null 2>&1 \
    || { printf 'renames-ledger-unreadable %s\n' "${mp#$root/}"; bad=1; }
  [ "$bad" -eq 0 ] || return 1
  awk -F'\t' -v src="${tsv#$root/}" '
    FILENAME == ARGV[1] {
      if ($1 == "L") live[$2] = 1
      else { ren[$2] = $3; key[++n] = $2 }
      next
    }
    /^#/ { next }
    { sub(/\r$/, "") }
    /^[ \t]*$/ { next }
    NF < 5 || $1 !~ /^[a-z0-9][a-z0-9-]*$/ || $4 !~ /^(plug|moved|both|no)$/ {
      print "renames-ledger-unreadable " src ":" FNR; bad = 1; next
    }
    { row[$1] = 1 }
    !($1 in ren) { print "renames-missing " $1; bad = 1; next }
    ren[$1] != $2 { print "renames-mismatch " $1 " " $2 " " ren[$1]; bad = 1 }
    END {
      for (i = 1; i <= n; i++) {
        k = key[i]
        if (k in live) { print "renames-live-key " k; bad = 1 }
        if (!(k in row)) { print "renames-orphan " k; bad = 1 }
        split("", seen); seen[k] = 1; t = ren[k]; hops = 0
        while (t != "null" && !(t in live)) {
          if ((t in seen) || ++hops > n) { print "renames-cycle " k; bad = 1; break }
          if (!(t in ren)) { print "renames-dangling " k " " t; bad = 1; break }
          seen[t] = 1; t = ren[t]
        }
      }
      exit bad
    }' <(jq -r '(.plugins[].name | strings | "L\t\(.)"), (.renames | to_entries[] | "R\t\(.key)\t\(.value)")' "$mp") "$tsv"
  rc=$?
  [ "$rc" -le 1 ] && return "$rc"
  printf 'renames-ledger-unreadable %s\n' "${tsv#$root/}"
  return 1
}

# pc_listing_fields <md_path> — "description<TAB>when_to_use<TAB>true|false" (disable-model-invocation) from the frontmatter; single-line values only.
# Split with ${line%%$'\t'*}, not read: a tab-only IFS collapses an empty when_to_use.
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_listing_fields
pc_listing_fields() {
  local fm dmi=false
  fm=$(awk '/^---$/{c++; next} c==1{print} c==2{exit}' "$1" 2>/dev/null)
  printf '%s\n' "$fm" | grep -q '^disable-model-invocation:[[:space:]]*true' && dmi=true
  printf '%s\t%s\t%s\n' \
    "$(printf '%s\n' "$fm" | sed -n 's/^description:[[:space:]]*//p' | head -1)" \
    "$(printf '%s\n' "$fm" | sed -n 's/^when_to_use:[[:space:]]*//p' | head -1)" \
    "$dmi"
}

# pc_listing_entry_cost <plugin_dir> — "<chars> <entries>": per skill and command, name + 4 + min(desc + " - " + when_to_use, 1536) bytes under LC_ALL=C, no separators.
# disable-model-invocation entries cost nothing (unmeasured: if the CLI lists the name, this undercounts name + 4); C bytes overcount UTF-8 by ~1%.
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_listing_entry_cost
pc_listing_entry_cost() {
  local pdir="$1" plug total=0 n=0 f name fields desc wtu dl
  plug=$(basename "$pdir")
  for f in "$pdir"/skills/*/SKILL.md "$pdir"/commands/*.md; do
    [ -f "$f" ] || continue
    case "$f" in
      */skills/*) name="$plug:$(basename "$(dirname "$f")")" ;;
      *)          name="$plug:$(basename "$f" .md)" ;;
    esac
    fields=$(pc_listing_fields "$f")
    case "$fields" in *$'\t'true) continue ;; esac
    desc=${fields%%$'\t'*}
    wtu=${fields#*$'\t'}; wtu=${wtu%%$'\t'*}
    dl=$(printf '%s%s' "$desc" "${wtu:+ - $wtu}" | LC_ALL=C wc -c | tr -d ' ')
    [ "$dl" -gt "$HOST_LISTING_MAX_DESC" ] && dl=$HOST_LISTING_MAX_DESC
    total=$(( total + ${#name} + 4 + dl )); n=$((n+1))
  done
  printf '%s %s' "$total" "$n"
}

# pc_frontmatter <md_path> — validate.sh's frontmatter FAILs for one SKILL.md, command or agent (kind by path), unprefixed, returns 1; misses invented keys, wrong model: values.
# validate.sh keys on this wording: reword 'missing frontmatter opener' or 'frontmatter not terminated' and its budget check runs on a broken file; a reworded linter line prints out of order.
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_frontmatter
pc_frontmatter() {
  local f="$1" d="" fm sname fields dsc wtu dlen bad=0
  local root='^(/|/.*/)?(plugins/[^/]+|\.claude)'
  local skill_re="$root/skills/[^/]+/SKILL\\.md\$" other_re="$root/(commands|agents)/[^/]+\\.md\$"
  if [[ $f =~ $skill_re ]]; then d="${f%SKILL.md}"
  elif [[ $f =~ $other_re ]]; then :
  else return 0
  fi
  if [ -n "$d" ] && [ ! -d "$d" ]; then
    return 0
  elif [ -n "$d" ] && [ -L "${d%/}" ]; then
    :
  elif [ ! -f "$f" ]; then
    [ -n "$d" ] || return 0
    printf '%s\n' "$d: SKILL.md missing"
    return 1
  elif ! head -1 "$f" | grep -q '^---$'; then
    printf '%s\n' "$f: missing frontmatter opener"; bad=1
  elif ! awk '/^---$/{c++} END{exit !(c>=2)}' "$f"; then
    printf '%s\n' "$f: frontmatter not terminated"; bad=1
  else
    fm=$(awk '/^---$/{c++; next} c==1{print} c==2{exit}' "$f")
    if [ -n "$d" ]; then
      grep -q '^name:' <<<"$fm" || { printf '%s\n' "$f: frontmatter missing name:"; bad=1; }
      sname=$(sed -n 's/^name:[[:space:]]*//p' <<<"$fm" | head -1)
      [ "$sname" = "$(basename "$d")" ] \
        || { printf '%s\n' "$f: name '$sname' does not match directory '$(basename "$d")'"; bad=1; }
      grep -q '^description:' <<<"$fm" || { printf '%s\n' "$f: frontmatter missing description:"; bad=1; }
      if ! grep -q '^disable-model-invocation:[[:space:]]*true' <<<"$fm"; then
        grep -q '^description:.*Use \(when\|before\|after\|during\)' <<<"$fm" \
          || { printf '%s\n' "$f: description lacks trigger phrasing (Use when/before/after/during) — a user-invoked skill sets disable-model-invocation: true instead"; bad=1; }
      fi
    else
      grep -q '^description:' <<<"$fm" || { printf '%s\n' "$f: frontmatter missing description:"; bad=1; }
      case "${f%/*}" in
        */agents)
          grep -q '^name:' <<<"$fm" || { printf '%s\n' "$f: frontmatter missing name:"; bad=1; }
          grep -q '^model:' <<<"$fm" || { printf '%s\n' "$f: frontmatter missing model: (pin a tier or use 'inherit')"; bad=1; }
          # effort: is optional: an agent without it runs at the session's level. Catches a level the host does not know, not a needless pin.
          grep -q '^effort:' <<<"$fm" && ! grep -qE '^effort:[[:space:]]*(low|medium|high|xhigh|max)[[:space:]]*$' <<<"$fm" \
            && { printf '%s\n' "$f: effort: is not one of low|medium|high|xhigh|max (leave it out to follow the session)"; bad=1; }
          # Catches an agent description with none of the three trigger forms; a vague or false trigger passes.
          # Why, limits, history: rationale/derivations/scripts-lib.md § pc_frontmatter: agent dispatch trigger
          grep -q '^description:.*\(Delegate when\|PROACTIVELY\|Spawned by\)' <<<"$fm" \
            || { printf '%s\n' "$f: agent description needs a dispatch trigger: Delegate when, PROACTIVELY, or a sub-dispatch marker (Spawned by)"; bad=1; }
          ;;
      esac
    fi
  fi
  case "$f" in .claude/skills/*|*/.claude/skills/*) return $bad ;; esac
  [ -f "$f" ] || return $bad
  fields=$(pc_listing_fields "$f")
  dsc=${fields%%$'\t'*}
  wtu=${fields#*$'\t'}; wtu=${wtu%%$'\t'*}
  grep -qE '^[>|]' <<<"$dsc"$'\n'"$wtu" \
    && { printf '%s\n' "$f: description or when_to_use uses a YAML block scalar — keep it a single line"; bad=1; }
  [ -n "$dsc" ] || return $bad
  dlen=$(printf '%s%s' "$dsc" "${wtu:+ - $wtu}" | wc -c | tr -d ' ')
  [ "$dlen" -le 500 ] || { printf '%s\n' "$f: description${wtu:+ + when_to_use} $dlen chars (max 500)"; bad=1; }
  grep -qE 'Trigger( words)?:' <<<"$dsc"$'\n'"$wtu" \
    && { printf '%s\n' "$f: description${wtu:+ or when_to_use} carries a 'Trigger words:' list — fold terms into the trigger sentence"; bad=1; }
  return $bad
}

# pc_hook_exec <plugin_dir> — per hooks/hooks.json, "<f>: invalid JSON" or a ${CLAUDE_PLUGIN_ROOT} script missing or not executable (bash/sh-led: missing only); returns 1.
# Misses a path not opening on ${CLAUDE_PLUGIN_ROOT}, a broken executable, a missing timeout (pc_hook_timeout); no dir or no jq returns 0.
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_hook_exec
pc_hook_exec() {
  local root="${1%/}" bad=0 f plugroot cmd script
  command -v jq >/dev/null 2>&1 || return 0
  [ -d "$root" ] || return 0
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    jq empty "$f" 2>/dev/null || { printf '%s\n' "$f: invalid JSON"; bad=1; continue; }
    plugroot=$(dirname "$(dirname "$f")")
    while IFS= read -r cmd; do
      script=$(_pc_hook_script "$cmd" "$plugroot")
      case "$script" in "$plugroot"/*) ;; *) continue ;; esac
      if [ -n "$(_pc_hook_interp "$cmd")" ]; then [ -f "$script" ] && continue
      else [ -x "$script" ] && continue; fi
      printf '%s\n' "$f: hook script $script missing or not executable"; bad=1
    done < <(jq -r '.. | .command? // empty' "$f")
  done < <(find "$root" -path '*/hooks/hooks.json')
  return $bad
}

# pc_mod_modules <plugins_root> — a hooks.json `modules` entry missing, not .ts/.tsx/.mts/.cts/.js/.mjs, without `export function|const register`, or a second entry: mod-module-* lines.
# Reads text only: a commented-out register passes, `export { register }` fails; `../x.ts` is resolved, not refused; no jq returns 0.
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_mod_modules
pc_mod_modules() {
  local root="${1%/}" bad=0 hj d p m n
  local re='export[[:space:]]+((async[[:space:]]+)?function|const)[[:space:]]+register([^[:alnum:]_$]|$)'
  command -v jq >/dev/null 2>&1 || return 0
  for hj in "$root"/*/hooks/hooks.json; do
    [ -f "$hj" ] || continue
    d=$(dirname "$hj"); p=$(basename "$(dirname "$d")")
    n=$(jq '(.modules | arrays | length) // 0' "$hj" 2>/dev/null)
    [ "${n:-0}" -gt 1 ] && { printf 'mod-module-count %s %s\n' "$p" "$n"; bad=1; }
    while IFS= read -r m; do
      if [ ! -f "$d/$m" ]; then
        printf 'mod-module-missing %s %s\n' "$p" "$m"; bad=1; continue
      fi
      case "$m" in
        *.ts|*.tsx|*.mts|*.cts|*.js|*.mjs) ;;
        *) printf 'mod-module-ext %s %s\n' "$p" "$m"; bad=1 ;;
      esac
      grep -qE "$re" "$d/$m" || { printf 'mod-module-no-register %s %s\n' "$p" "$m"; bad=1; }
    done < <(jq -r '.modules | arrays | .[] | tostring' "$hj" 2>/dev/null)
  done
  return $bad
}

# pc_mod_kit <plugins_root> <canonical> — a cc-kit.ts copy not byte-identical to <canonical>, a kit not exporting hostOf, or a hooks file defining its own `function hostOf(`.
# Prints mod-kit-drift|mod-host-unexported|mod-host-paste <file>. Proves copies match, not that the kit is right; an arrow or renamed hostOf is missed.
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_mod_kit
pc_mod_kit() {
  local root="${1%/}" canon="$2" kdir d f bad=0
  [ -r "$canon" ] || return 0
  kdir=$(dirname "$canon")
  while IFS= read -r f; do
    [ -f "$f" ] || continue
    cmp -s "$canon" "$f" || { printf 'mod-kit-drift %s\n' "$f"; bad=1; }
  done < <(find "$root" -mindepth 3 -maxdepth 5 -path '*/hooks/cc-kit.ts' 2>/dev/null | sort
           printf '%s\n' "$kdir/kit-harness/hooks/cc-kit.ts")
  grep -qF 'export function hostOf(' "$canon" || { printf 'mod-host-unexported %s\n' "$canon"; bad=1; }
  while IFS= read -r d; do
    [ -d "$d" ] || continue
    while IFS= read -r f; do
      [ -n "$f" ] && [ "$f" != "$d/cc-kit.ts" ] || continue
      printf 'mod-host-paste %s\n' "$f"; bad=1
    done < <(grep -rlE '(^|[^A-Za-z0-9_$.])function[[:space:]]+hostOf[[:space:]]*\(' "$d" --include='*.ts' \
               --include='*.tsx' --include='*.mts' --include='*.cts' --include='*.js' --include='*.mjs' 2>/dev/null | sort)
  done < <(find "$root" -mindepth 2 -maxdepth 4 -type d -name hooks 2>/dev/null | sort
           printf '%s\n' "$kdir/kit-harness/hooks")
  return $bad
}

# pc_browser_copies <plugins_root> — the browser drivers' shared block (Stalled, write_by(), browser_env(), leftover()) in ccm-design's snapshot.sh and ccm-work's preview-check.sh not byte-identical to ccm-design's render-check.py.
# Prints browser-copy-drift|browser-copy-missing <file>. Proves the copies match, not that the code is right; a copy in any other file is not looked for.
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_browser_copies
pc_browser_copies() {
  local root="${1%/}" canon want got f bad=0
  canon="$root/ccm-design/parts/design-kit/scripts/render-check.py"
  [ -r "$canon" ] || return 0
  want=$(_pc_browser_block "$canon")
  [ -n "$want" ] || { printf 'browser-copy-missing %s\n' "$canon"; return 1; }
  for f in "$root/ccm-design/parts/design-kit/scripts/snapshot.sh" "$root/ccm-work/parts/taskmaster/scripts/preview-check.sh"; do
    got=""; [ -r "$f" ] && got=$(_pc_browser_block "$f")
    if [ -z "$got" ]; then printf 'browser-copy-missing %s\n' "$f"; bad=1
    elif [ "$got" != "$want" ]; then printf 'browser-copy-drift %s\n' "$f"; bad=1; fi
  done
  return $bad
}
# _pc_browser_block <file>: the lines from the block's comment to the end of leftover()'s body, blank lines inside kept and trailing ones dropped
_pc_browser_block() {
  awk '
    /^# Stalled, write_by\(\), browser_env\(\) and leftover\(\):/ { on = 1 }
    !on || done { next }
    lo && $0 != "" && substr($0, 1, 4) != "    " { done = 1; next }
    /^def leftover\(profile\):/ { lo = 1 }
    $0 == "" { gap = gap "\n"; next }
    { printf "%s%s\n", gap, $0; gap = "" }
  ' "$1"
}

# pc_role_floors <registry_md> <plugins_root> — role-floors.md rows against agent model:/floor:/floor-reason: frontmatter: "fail <validate.sh text>" per violation, "exempt <agent>: <reason>".
# Misses a false floor-reason, floor: values other than none, agents with no model:. Keep `done < <(…)`, grep -qxF (a * key globs under case) and bash 3.2.
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_role_floors
pc_role_floors() {
  local rf="$1" root="${2%/}" rows="" keys="" seen="" dup="" bad=0
  local row nf key tier ap fm af fmb m k fl fr rel has
  [ -f "$rf" ] && rows=$(awk '/^```/{f=!f; next} f' "$rf" | grep -v '^[[:space:]]*$' || true)
  if [ -z "$rows" ]; then
    printf 'fail %s\n' "role-floors registry: $rf missing, empty, or has no parseable rows"
    bad=1
  else
    while IFS= read -r row; do
      [ -n "$row" ] || continue
      nf=$(printf '%s\n' "$row" | awk '{print NF}')
      key=$(printf '%s\n' "$row" | awk '{print $1}')
      tier=$(printf '%s\n' "$row" | awk '{print $2}')
      if printf '%s\n' "$seen" | grep -qxF "$key"; then
        printf '%s\n' "$dup" | grep -qxF "$key" \
          || { printf 'fail %s\n' "role-floors registry: $key appears more than once"; bad=1; dup="$dup
$key"; }
      else
        seen="$seen
$key"
      fi
      if [ "$nf" -ne 2 ] || ! printf '%s' "$key" | grep -qE '^[a-z0-9-]+:[a-z0-9-]+$'; then
        printf 'fail %s\n' "role-floors registry: $key tier '$tier' is not one of haiku|sonnet|opus|fable"
        bad=1; continue
      fi
      case "$tier" in
        haiku|sonnet|opus|fable) ;;
        *) printf 'fail %s\n' "role-floors registry: $key tier '$tier' is not one of haiku|sonnet|opus|fable"
           bad=1; continue ;;
      esac
      ap="$root/${key%%:*}/agents/${key##*:}.md"
      if [ ! -f "$ap" ]; then
        printf 'fail %s\n' "role-floors registry: $key resolves to no agent file ($ap)"
        bad=1; continue
      fi
      fm=$(awk '/^---$/{c++; next} c==1' "$ap" \
           | sed -n 's/^model:[[:space:]]*//p' | head -1 \
           | sed -e 's/\r$//' -e 's/[[:space:]]*$//')
      [ "$tier" = "$fm" ] \
        || { printf 'fail %s\n' "role-floors registry: $key tier '$tier' != $ap frontmatter model '$fm'"; bad=1; }
      keys="$keys
$key"
    done < <(printf '%s\n' "$rows")
  fi
  while IFS= read -r af; do
    [ -f "$af" ] || continue
    fmb=$(awk '/^---$/{c++; next} c==1' "$af")
    m=$(printf '%s\n' "$fmb" | sed -n 's/^model:[[:space:]]*//p' | head -1 \
        | sed -e 's/\r$//' -e 's/[[:space:]]*$//')
    [ -n "$m" ] || continue
    [ "$m" = "inherit" ] && continue
    rel="${af#"$root"/}"
    k="${rel%%/*}:$(basename "$af" .md)"
    fl=$(printf '%s\n' "$fmb" | sed -n 's/^floor:[[:space:]]*//p' | head -1 \
         | sed -e 's/\r$//' -e 's/[[:space:]]*$//')
    fr=$(printf '%s\n' "$fmb" | sed -n 's/^floor-reason:[[:space:]]*//p' | head -1 \
         | sed -e 's/\r$//' -e 's/[[:space:]]*$//')
    has=0
    printf '%s\n' "$keys" | grep -qxF "$k" && has=1
    if [ "$has" -eq 1 ] && [ "$fl" = "none" ]; then
      printf 'fail %s\n' "$af: has a role-floors row AND 'floor: none' - a row means floored"
      bad=1; continue
    fi
    if [ "$fl" = "none" ]; then
      if [ -z "$(printf '%s' "$fr" | tr -d '[:space:]')" ]; then
        printf 'fail %s\n' "$af: 'floor: none' requires a non-empty floor-reason:"
        bad=1
      else
        printf 'exempt %s: %s\n' "$af" "$fr"
      fi
      continue
    fi
    case "$m" in
      haiku|sonnet|opus|fable) ;;
      *) printf 'fail %s\n' "$af: frontmatter model '$m' is not inherit or one of haiku|sonnet|opus|fable"
         bad=1; continue ;;
    esac
    [ "$has" -eq 1 ] \
      || { printf 'fail %s\n' "$af: pins model '$m' but has neither a role-floors row nor 'floor: none'"; bad=1; }
  done < <(find "$root" -path '*/agents/*.md' -type f | sort)
  return $bad
}

_pc_tool_fit_units() { # <file> <agent|ref> — "<line>\t<sentence>" per prose sentence outside a blessed block
  awk -v mode="$2" '
    function flush(   rest, start, seg, m) {
      if (buf == "") return
      if (index(buf, "<!-- tool-fit-ok:")) blk = 1
      rest = buf
      while (rest != "") {
        if (match(rest, /[.!?][)"'"'"'*_`]*[[:space:]]+/)) { seg = substr(rest, 1, RSTART + RLENGTH - 1); rest = substr(rest, RSTART + RLENGTH) }
        else { seg = rest; rest = "" }
        start = cur
        if (match(seg, /^[[:space:]]*\034[0-9]+\035/)) { m = substr(seg, RSTART, RLENGTH); gsub(/[^0-9]/, "", m); start = m }
        while (match(seg, /\034[0-9]+\035/)) {
          m = substr(seg, RSTART, RLENGTH); gsub(/[^0-9]/, "", m); cur = m
          seg = substr(seg, 1, RSTART - 1) substr(seg, RSTART + RLENGTH)
        }
        if (seg ~ /[^[:space:]]/) pend = pend start "\t" descr(seg) "\n"
      }
      buf = ""
    }
    # ok carries a blessed block to the fence below it.
    function endblock() {
      flush()
      if (pend != "") { if (!blk) printf "%s", pend; ok = blk }
      pend = ""; blk = 0
    }
    # that/which/who or the user as subject describes, not orders: \037 splits the verb. `after that run`: a demonstrative.
    function descr(s,   l, out, j, d) {
      s = " " s; l = tolower(s); out = ""
      while (match(l, /[^a-z0-9_](that|which|who)([[:space:]]+([a-z]+ly|also|then|still|now|would|could|can|may|might|will|should|must|does))*[[:space:]]+(run|execute|invoke|write|save|persist|append|store|create|use|pipe|call|compute|take|seed|verify)|[^a-z0-9_]users?([[:space:]]+([a-z]+ly|also|then|would|could|can|may|might|will|should|must|to|whether))*[[:space:]]+(run|execute|invoke|write|save|persist|append|store|create|use|pipe|call|compute|take|seed|verify)/)) {
        j = RSTART + RLENGTH - 1
        d = substr(l, RSTART + 1, 4) == "that" && substr(l, 1, RSTART) ~ /(^|[^a-z])(after|before|do|did|once|like|with)[[:space:]]*$/
        while (substr(l, j, 1) !~ /[[:space:]]/) j--
        out = out substr(s, 1, j + 1) (d ? "" : "\037")
        s = substr(s, j + 2); l = substr(l, j + 2)
      }
      return substr(out s, 2)
    }
    function add(line) { buf = buf (buf == "" ? "" : " ") "\034" NR "\035" line }
    NR == 1 && /^---[[:space:]]*$/ { fm = 1; next }
    fm == 1 { if (/^---[[:space:]]*$/) fm = 2; next }
    /^[[:space:]]*```/ {
      endblock()
      if (!fence && mode == "agent" && !ok && $0 ~ /^[[:space:]]*```[[:space:]]*(bash|sh|shell|zsh|console)[[:space:]]*$/)
        printf "%s\t%s\n", NR, "a ```shell block"
      fence = !fence; next
    }
    fence { next }
    /^[[:space:]]*$/ { endblock(); next }
    /^[[:space:]]*(#|\|)/ { flush(); add($0); flush(); next }
    /^[[:space:]]*([-*+]|[0-9]+[.)])[[:space:]]/ { flush() }
    { add($0) }
    END { endblock() }
  ' "$1" 2>/dev/null
}

# pc_agent_tool_fit <plugins_root> — an agent body, or a <dir>/references/<f>.md it names, ordering a shell run, a hash or a ```bash fence without Bash, or a file write without Write/Edit.
# Prints "tool-fit <plugin>:<agent> lacks <Bash|Write> — …". Misses dispatch prompts, two hops, SKILL.md, implied acts. Escape: `<!-- tool-fit-ok: <why> -->`.
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_agent_tool_fit
pc_agent_tool_fit() {
  local root="${1:-plugins}" bad=0 tab af p n tools nob now ref rf src kind units hits want re ln s
  local SKIP='\b(never|cannot|can.t|do not|don.t|does not|doesn.t|must not|no (bash|shell|write|edit|tools?|files?))\b|main thread|\b(the|your) (caller|dispatcher|orchestrator)\b|\bcaller.s\b'
  local SHELL_RE='\b(run|runs|execute|executes|invoke|invokes)[[:space:]]+`(git|npm|npx|pnpm|yarn|composer|php|node|python3?|bash|sh|jq|curl|make)\b|\brun[[:space:]]+git[[:space:]]+[a-z]|\b(run|runs|use|uses|pipe|pipes|call|calls|compute|computes|take|takes|seed|seeds|verify|execute|executes|invoke|invokes)\b[^;,`]{0,40}(`[^`]*\b(cksum|shasum|sha(1|224|256|384|512)sum|md5sum|b2sum)\b|\b(cksum|shasum|sha(1|224|256|384|512)sum|md5sum|b2sum)\b([[:space:]]*\||[[:space:]]+[^[:space:]`]*[/.][[:alnum:]]))|\b(compute|computes|take|takes|seed|seeded|seeds)[[:space:]]+(it[[:space:]]+)?(from[[:space:]]+)?(a|the)[[:space:]]+hash\b|^[0-9]+[[:space:]]+([-*+]|[0-9]+[.)])?[[:space:]]*(\*\*)?hash[[:space:]]+(the|it|a)\b|```shell'
  local WRITE_RE='\b(write|writes|save|saves|persist|persists|append|appends|store|stores|create|creates)\b[^`]{0,80}\b(to|into|in|at|under)[[:space:]]+`[^`]+\.(md|json|jsonl|tsv|csv|txt|patch|ya?ml|html|log)`|\b(write|create)[[:space:]]+`[^`]+\.(md|json|jsonl|tsv|csv|txt|patch|ya?ml|html|log)`'
  tab=$(printf '\t')
  while IFS= read -r af; do
    tools=$(awk 'NR == 1 && !/^---/ { exit } /^---[[:space:]]*$/ { c++; if (c == 2) exit; next }
                 c == 1 && /^tools:/ { sub(/^tools:[[:space:]]*/, ""); print; exit }' "$af" 2>/dev/null)
    [ -n "$tools" ] || continue
    tools=",$(printf '%s' "$tools" | tr -d " \t\"'[]"),"
    case "$tools" in *,Bash,*|*,Bash\(*) nob=1 ;; *) nob=0 ;; esac
    case "$tools" in *,Write,*|*,Edit,*|*,MultiEdit,*) now=1 ;; *) now=0 ;; esac
    [ "$nob$now" = 11 ] && continue
    p=${af#"$root"/}; p=${p%%/*}; n=$(basename "$af" .md)
    while IFS="$tab" read -r kind src; do
      [ -f "$src" ] || continue
      units=$(_pc_tool_fit_units "$src" "$kind" | grep -viE "$SKIP")
      [ -n "$units" ] || continue
      for want in Bash Write; do
        if [ "$want" = Bash ]; then [ "$nob" = 0 ] || continue; re=$SHELL_RE
        else [ "$now" = 0 ] || continue; re=$WRITE_RE; fi
        hits=$(printf '%s\n' "$units" | grep -iE "$re") || continue
        while IFS="$tab" read -r ln s; do
          printf 'tool-fit %s:%s lacks %s — %s:%s: %.110s\n' "$p" "$n" "$want" "$src" "$ln" \
            "$(printf '%s' "$s" | tr -d '\037' | tr -s ' ' | sed 's/^ //')"
        done <<EOF_TF_HITS
$hits
EOF_TF_HITS
        bad=1
      done
    done <<EOF_TF
$(printf 'agent\t%s\n' "$af"
  grep -oE '[A-Za-z0-9_-]+/references/[A-Za-z0-9._-]+\.md' "$af" 2>/dev/null | sort -u | while IFS= read -r ref; do
    for rf in "$root/$p/skills/$ref" "$root"/*/skills/"$ref"; do
      [ -f "$rf" ] && { printf 'ref\t%s\n' "$rf"; break; }
    done
  done)
EOF_TF
  done < <(find "$root" -path '*/agents/*.md' -type f 2>/dev/null | sort)
  return "$bad"
}

# pc_agent_skill_reach <plugins_root> — an agent told to load a backticked skill with no Skill tool, no `skills:` preload and no ${CLAUDE_PLUGIN_ROOT} path in the sentence; or a bestpractices-skill name its body never states.
# Prints "skill-reach <plugin>:<agent> — …". Misses a skill named without "load", dispatch prompts, a path that resolves to nothing, WebFetch and MCP needs. Escape: `<!-- tool-fit-ok: <why> -->`.
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_agent_skill_reach
pc_agent_skill_reach() {
  local root="${1:-plugins}" bad=0 tab af p n tools pre bp body ln s sk
  tab=$(printf '\t')
  while IFS= read -r af; do
    p=${af#"$root"/}; p=${p%%/*}; n=$(basename "$af" .md)
    tools=$(awk 'NR == 1 && !/^---/ { exit } /^---[[:space:]]*$/ { c++; if (c == 2) exit; next }
                 c == 1 && /^tools:/ { sub(/^tools:[[:space:]]*/, ""); print; exit }' "$af" 2>/dev/null)
    [ -n "$tools" ] || continue
    pre=$(awk '/^---[[:space:]]*$/ { c++; if (c == 2) exit; next } c == 1 && /^skills:/ { sub(/^skills:[[:space:]]*/, ""); print; exit }' "$af" \
      | tr -d '[]"\047 ' | tr ',' '\n' | sed 's/.*://' | grep -v '^$')
    bp=$(awk '/^---[[:space:]]*$/ { c++; if (c == 2) exit; next } c == 1 && /^bestpractices-skill:/ { sub(/^bestpractices-skill:[[:space:]]*/, ""); print; exit }' "$af" \
      | tr -d ' ' | tr ',' '\n' | grep -v '^$')
    body=$(_pc_tool_fit_units "$af" agent)
    case ",$(printf '%s' "$tools" | tr -d " \t\"'[]")," in
      *,Skill,*) ;;
      *)
        while IFS="$tab" read -r ln s; do
          [ -n "$s" ] || continue
          case "$s" in *CLAUDE_PLUGIN_ROOT*) continue ;; esac
          printf '%s' "$s" | grep -qE '(^|[^A-Za-z])[Ll]oad[[:space:]]+((the|this|its|each|every|any|a|an)[[:space:]]+)?([A-Za-z-]+.s[[:space:]]+)?`[a-z0-9-]+`[^.]{0,40}[[:space:]]skills?([^A-Za-z]|$)' || continue
          printf '%s' "$s" | grep -qiE '\b(never|cannot|can.t|do not|don.t)[[:space:]]+load' && continue
          sk=$(printf '%s' "$s" | sed -E 's/.*[Ll]oad[[:space:]]+((the|this|its|each|every|any|a|an)[[:space:]]+)?([A-Za-z-]+.s[[:space:]]+)?`([a-z0-9-]+)`.*/\4/')
          [ -n "$pre" ] && printf '%s\n' "$pre" | grep -qxF -- "$sk" && continue
          printf 'skill-reach %s:%s — %s:%s: told to load `%s` with no Skill tool, no skills: preload and no ${CLAUDE_PLUGIN_ROOT} path: %.110s\n' \
            "$p" "$n" "$af" "$ln" "$sk" "$(printf '%s' "$s" | tr -d '\037' | tr -s ' ' | sed 's/^ //')"
          bad=1
        done <<EOF_SR
$body
EOF_SR
        ;;
    esac
    while IFS= read -r sk; do
      [ -n "$sk" ] || continue
      printf '%s\n' "$body" | grep -qF -- "$sk" && continue
      printf 'skill-reach %s:%s — %s: bestpractices-skill `%s` is never named in the body (the agent never sees its frontmatter)\n' "$p" "$n" "$af" "$sk"
      bad=1
    done <<EOF_BP
$bp
EOF_BP
  done < <(find "$root" -path '*/agents/*.md' -type f 2>/dev/null | sort)
  return "$bad"
}

# pc_stray_dirs <plugins_root> — a <root>/*/ dir with no plugin.json, no git-tracked file and no *.md/*.json outside dot-dirs: prints "stray <name>", returns 1.
# An untracked dir holding any .md or .json reads as a half-made plugin, not stray; one tracked file makes any dir non-stray.
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_stray_dirs
pc_stray_dirs() {
  local root="${1%/}" bad=0 dir
  for dir in "$root"/*/; do
    [ -d "$dir" ] || continue
    [ -f "${dir}.claude-plugin/plugin.json" ] && continue
    [ "$(git -C "$dir" ls-files -- . 2>/dev/null | wc -l | tr -d ' ')" = 0 ] || continue
    find "$dir" -mindepth 1 -name '.*' -prune -o -type f \( -name '*.md' -o -name '*.json' \) -print 2>/dev/null \
      | grep -q . && continue
    printf 'stray %s\n' "$(basename "$dir")"
    bad=1
  done
  return $bad
}

# pc_route_prompt_literals <hook> — literal /plugin:command tokens on the hook's non-comment lines: prints them space-joined, returns 1.
# Misses tokens built at run time, uppercase or one-letter names, a heredoc line opening with #; over-reports trailing comments and other /ab:cd text.
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_route_prompt_literals
pc_route_prompt_literals() {
  local hook="$1" lits
  [ -f "$hook" ] || return 0
  lits=$(grep -v '^[[:space:]]*#' "$hook" 2>/dev/null \
    | grep -oE '/[a-z][a-z0-9-]+:[a-z][a-z0-9-]+' | sort -u | tr '\n' ' ')
  [ -n "$lits" ] || return 0
  printf '%s\n' "${lits% }"
  return 1
}

# pc_route_prompt_greps <hook> — over 4 lines piping printf .%s. "$head" into grep (two refusals, the look test and the work gate): prints the count, returns 1.
# Misses greps spelt another way and a widened alternation in an existing grep; counts lines, so two on one line count once.
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_route_prompt_greps
pc_route_prompt_greps() {
  local hook="$1" n
  [ -f "$hook" ] || return 0
  n=$(grep -c 'printf .%s. "\$head" | grep' "$hook" 2>/dev/null)
  [ "${n:-0}" -le 4 ] && return 0
  printf '%s\n' "$n"
  return 1
}

# pc_gating_catch <validate.json> — a `claude plugin validate --json` gatingHooks entry with hasCatch false: prints "<module> <hook>", returns 1; an unreadable report fails too.
# Misses a fail-open .catch, events the host does not count as gating, and every CLI before 2.1.290 (no gatingHooks key); no jq returns 0.
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_gating_catch
pc_gating_catch() {
  local f="$1" hits
  command -v jq >/dev/null 2>&1 || return 0
  [ -s "$f" ] || { printf 'unreadable report %s\n' "$f"; return 1; }
  hits=$(jq -r '.. | objects | .gatingHooks? | arrays | .[] | select(.hasCatch == false)
    | "\(.module) \(.hook)"' "$f" 2>/dev/null) || { printf 'unreadable report %s\n' "$f"; return 1; }
  [ -n "$hits" ] || return 0
  printf '%s\n' "$hits"
  return 1
}

# pc_plugin_root_quoting <plugins_root> — a fenced or code-span line in commands/ or skills/ .md running an unquoted ${CLAUDE_PLUGIN_ROOT} path as the command or an interpreter's script.
# Prints "plugin-root-unquoted <plugin> <path>:<line>". Misses plain prose, indented code, unlisted wrappers and launchers, the path as an argument, agents, READMEs.
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_plugin_root_quoting
pc_plugin_root_quoting() {
  local root="${1%/}" d
  [ -d "$root" ] || return 0
  for d in "$root"/*/; do
    d=${d%/}
    [ -d "$d/commands" ] && find "$d/commands" -maxdepth 1 -type f -name '*.md'
    [ -d "$d/skills" ] && find "$d/skills" -type f -name '*.md'
  done | sort | tr '\n' '\0' | xargs -0 -r awk -v root="$root" '
    BEGIN {
      R = "[$][{]?CLAUDE_PLUGIN_ROOT"
      OPT = "(--?[A-Za-z-]*[ \t]+)*"
      WRAP = "((sudo|env)[ \t]+" OPT "|[A-Za-z_][A-Za-z0-9_]*=(\"[^\"]*\"|\047[^\047]*\047|[^ \t]*)[ \t]+)*"
      INTERP = "(bash|sh|node|python3?)[ \t]+" OPT
      SPAN = "^[ \t]*" WRAP "(" INTERP R "|" R "[^ \t]*([.](sh|bash|py|mjs|cjs|js|ts)[ \t]*$|[ \t]+[^ \t]))"
      LINE = "(^|[;&|(])[ \t]*" WRAP "(" INTERP ")?" R
      ANY = "(^|[^A-Za-z0-9_./-])" INTERP R
    }
    function hit(ln,  rel) {
      if (FILENAME == lastf && ln == lastl) return
      lastf = FILENAME; lastl = ln
      rel = substr(FILENAME, length(root) + 2)
      printf "plugin-root-unquoted %s %s:%d\n", substr(rel, 1, index(rel, "/") - 1), substr(rel, index(rel, "/") + 1), ln
      found = 1
    }
    function add(t) {
      if (!bufline && t ~ /[^ \t]/) bufline = FNR
      buf = buf t
    }
    FNR == 1 { fch = ""; open = 0 }
    fch != "" {
      if (match($0, /^[ \t]*(```+|~~~+)[ \t]*$/)) {
        f = $0; gsub(/[ \t]/, "", f)
        if (substr(f, 1, 1) == fch && length(f) >= flen) { fch = ""; next }
      }
      if ($0 ~ LINE || $0 ~ ANY) hit(FNR)
      next
    }
    match($0, /^[ \t]*(```+|~~~+)/) {
      f = substr($0, RSTART, RLENGTH); sub(/^[ \t]*/, "", f)
      if (substr(f, 1, 1) == "~" || substr($0, RSTART + RLENGTH) !~ /`/) {
        fch = substr(f, 1, 1); flen = length(f); open = 0; next
      }
    }
    /^[ \t]*$/ { open = 0; next }
    {
      s = $0
      if (open) add(" ")
      while (match(s, /`+/)) {
        pre = substr(s, 1, RSTART - 1); run = substr(s, RSTART, RLENGTH); s = substr(s, RSTART + RLENGTH)
        if (!open) { open = length(run); buf = ""; bufline = 0; continue }
        add(pre)
        if (length(run) == open) { if (buf ~ SPAN) hit(bufline); open = 0 }
        else add(run)
      }
      if (open) add(s)
    }
    END { exit found }' || return 1
}

# pc_undefined_terms [plugins_root] [watchlist] [glossary_md] — a watchlist term in installer text with no "## Words we use" row: prints "undefined-term <file> <term>", returns 1.
# Misses every term not on the watchlist, word forms past a plural s, agent descriptions and skill bodies, and whether a row's definition is right; a term inside a longer hyphenated word is no hit.
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_undefined_terms
pc_undefined_terms() {
  local root="${1:-plugins}" watch="${2:-scripts/glossary-watchlist.txt}" gloss="${3:-README.md}" undef out
  if [ ! -f "$watch" ]; then printf 'undefined-term %s (watchlist missing)\n' "$watch"; return 1; fi
  [ -f "$gloss" ] || gloss=/dev/null
  undef=$(awk -v G="$gloss" '
    FILENAME == G {
      if (/^## Words we use/) on = 1; else if (/^## /) on = 0
      else if (on && /^\|/) { c = $0; sub(/^\|[ \t]*/, "", c); sub(/[ \t]*\|.*$/, "", c); gsub(/[`*]/, "", c); def[tolower(c)] = 1 }
      next
    }
    /^[ \t]*(#|$)/ { next }
    { t = tolower($0); gsub(/^[ \t]+|[ \t]+$/, "", t); if (!(t in def)) print t }' "$gloss" "$watch")
  [ -n "$undef" ] || return 0
  out=$({
    find "$root" -mindepth 2 -maxdepth 2 -name README.md -exec awk '
      FNR == 1 { f = 0 } /^[ \t]*(```|~~~)/ { f = !f; next } !f { print FILENAME "\t" $0 }' {} +
    find "$root" -mindepth 3 -maxdepth 4 \( -path "$root/*/skills/*/SKILL.md" -o -path "$root/*/commands/*.md" \) -exec awk '
      FNR == 1 { c = 0 } /^---[ \t]*$/ { c++; next } c == 1 && /^(description|when_to_use):/ { print FILENAME "\t" $0 }' {} +
    find "$root" -mindepth 3 -maxdepth 3 -path "$root/*/.claude-plugin/plugin.json" -exec jq -r '[input_filename, (.description // "")] | @tsv' {} +
  } 2>/dev/null | TERMS="$undef" awk -F'\t' '
    BEGIN { n = split(ENVIRON["TERMS"], T, "\n"); for (i = 1; i <= n; i++) { r = T[i]; gsub(/[- ]/, "[- ]?", r); R[i] = "(^|[^a-z0-9_-])" r "s?([^a-z0-9_-]|$)" } }
    { s = tolower(substr($0, length($1) + 2))
      for (i = 1; i <= n; i++) if (!(($1, i) in seen) && s ~ R[i]) { seen[$1, i] = 1; print "undefined-term " $1 " " T[i] } }' | sort -u)
  [ -n "$out" ] || return 0
  printf '%s\n' "$out"
  return 1
}

# pc_scan_floor <label> <visited> <pathspec>... — a caller's loop that visited no file, or fewer than git tracks (and the disk holds) under its pathspecs: prints "scan-floor <label> visited <n> of <m> tracked", returns 1.
# Misses a loop that visits every file and checks nothing in it, scope its pathspecs never name, and partial loss outside a git work tree, where only the zero floor holds.
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_scan_floor
pc_scan_floor() {
  local label="$1" visited="$2" tracked=0 f
  shift 2
  case "$visited" in ''|*[!0-9]*)
    printf 'scan-floor %s visited %s (not a count)\n' "$label" "${visited:-<empty>}"
    return 1 ;;
  esac
  if [ $# -gt 0 ] && git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    while IFS= read -r -d '' f; do
      [ -e "$f" ] && tracked=$((tracked + 1))
    done < <(git ls-files -z -- "$@" 2>/dev/null)
  fi
  [ "$visited" -gt 0 ] && [ "$visited" -ge "$tracked" ] && return 0
  printf 'scan-floor %s visited %s of %s tracked\n' "$label" "$visited" "$tracked"
  return 1
}

# pc_hidden_chars <root>... — a zero-width, bidi, soft-hyphen, word-joiner, mid-file BOM or Unicode tag character in a UTF-8 file under the roots prints "hidden-char <path>:<line>:<col> U+XXXX"; reading no file prints "hidden-char-scan-empty <roots>". Returns 1 on either, 2 with no python3.
# Misses homoglyphs, characters written as \u escapes, files not UTF-8, symlinked files, .git and node_modules, and a ZWJ or ZWNJ between two visible non-ASCII characters (emoji, Arabic, Indic), exempt on purpose; a flag emoji's tag characters do fail.
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_hidden_chars
pc_hidden_chars() {
  [ $# -gt 0 ] || set -- plugins
  command -v python3 >/dev/null 2>&1 || { printf 'hidden-char-scan-unavailable (no python3)\n'; return 2; }
  find "$@" \( -name .git -o -name node_modules \) -prune -o -type f -print0 2>/dev/null | python3 -I -c '
import re, sys
FIND = re.compile("[\u200b-\u200d\u2060\ufeff\u00ad\u202a-\u202e\u2066-\u2069\U000e0000-\U000e007f]")
JOIN = "\u200c\u200d"
read = bad = 0
for raw in sys.stdin.buffer.read().split(b"\0"):
    if not raw:
        continue
    try:
        with open(raw, "rb") as fh:
            text = fh.read().decode("utf-8")
    except (OSError, UnicodeDecodeError):
        continue
    read += 1
    for m in FIND.finditer(text):
        i = m.start()
        ch = text[i]
        if ch == "\ufeff" and i == 0:
            continue
        if (ch in JOIN and 0 < i < len(text) - 1 and ord(text[i - 1]) > 127 and ord(text[i + 1]) > 127
                and not FIND.match(text, i - 1) and not FIND.match(text, i + 1)):
            continue
        line = text.count("\n", 0, i) + 1
        col = i - text.rfind("\n", 0, i)
        print("hidden-char %s:%d:%d U+%04X" % (raw.decode("utf-8", "replace"), line, col, ord(ch)))
        bad = 1
if read == 0:
    print("hidden-char-scan-empty " + sys.argv[1])
    bad = 1
sys.exit(bad)
' "$*"
}

# pc_prose_fidelity <old_md> <new_md> — net loss between two versions of one prose file: fewer negations in total, a condition word (unless, only if, otherwise, …) dropped, binding modals traded for permissive ones, or a code span, number or link gone; prints one "fidelity-<kind> <items>" line per kind, returns 1 if any, 2 if a file is unreadable or python3 is missing.
# Misses fenced code blocks, a negation moved to another word ("not X" to "never X" keeps the total), a rule cut whole with no such word in it, a bare 1, list numbers, a fact moved to another sentence, and whether the loss was the point of the edit.
# Why, limits, history: rationale/derivations/scripts-lib.md § pc_prose_fidelity
pc_prose_fidelity() {
  command -v python3 >/dev/null 2>&1 || return 2
  [ -r "$1" ] && [ -r "$2" ] || return 2
  python3 -I -c '
import re, sys
from collections import Counter
Q = chr(39)
def load(path):
    with open(path, "rb") as fh:
        t = fh.read().decode("utf-8", "replace")
    t = t.replace(chr(0x2019), Q).replace(chr(0x2018), Q)
    t = re.sub(r"(?ms)^[ \t]*(`{3,}|~{3,}).*?^[ \t]*\1[^\n]*$", " ", t)
    spans = Counter(re.findall(r"`[^`\n]+`", t))
    t = re.sub(r"`[^`\n]+`", " ", t)
    links = Counter(re.findall(r"\]\(([^)\s]+)", t))
    t = re.sub(r"\]\([^)]*\)", "] ", t)
    links.update(re.findall(r"https?://[^\s)>\]]*[^\s)>\].,;:!?]", t))
    t = re.sub(r"https?://[^\s)>\]]+", " ", t)
    t = re.sub(r"(?m)^[ \t]*\d+[.)][ \t]", " ", t)
    nums = Counter(n for n in re.findall(r"(?<![\w.-])\d+(?:[.,]\d+)*%?", t) if n != "1")
    low = t.lower().replace("n" + Q + "t", " not")
    def count(pattern):
        return Counter(m.group(0) for m in re.finditer(pattern, low))
    return {
        "neg": count(r"\b(?:not|never|no|cannot|without|nothing|none|nor|neither|unable)\b"),
        "cond": count(r"\b(?:unless|only\s+if|only\s+when|as\s+long\s+as|so\s+long\s+as|provided\s+that|otherwise|except\s+(?:when|if))\b"),
        "bind": count(r"\b(?:must|shall|required|needs?\s+to|ha(?:ve|s)\s+to)\b"),
        "perm": count(r"\b(?:may|might|can|could|optional|optionally)\b"),
        "span": spans, "num": nums, "link": links,
    }
def norm(c):
    return Counter({re.sub(r"\s+", " ", k): v for k, v in c.items()})
def show(c, sign):
    items = ["%s %s%d" % (k, sign, v) for k, v in sorted(c.items())]
    return ", ".join(items[:6]) + (", and %d more" % (len(items) - 6) if len(items) > 6 else "")
try:
    old, new = load(sys.argv[1]), load(sys.argv[2])
except OSError:
    sys.exit(2)
out = []
on, nn = norm(old["neg"]), norm(new["neg"])
if sum(nn.values()) < sum(on.values()):
    out.append("fidelity-negation-dropped " + show(on - nn, "-"))
lost = norm(old["cond"]) - norm(new["cond"])
if lost:
    out.append("fidelity-condition-dropped " + show(lost, "-"))
bl, pg = norm(old["bind"]) - norm(new["bind"]), norm(new["perm"]) - norm(old["perm"])
if bl and pg:
    out.append("fidelity-modal-weakened " + show(bl, "-") + "; " + show(pg, "+"))
for key, kind in (("span", "code-span-missing"), ("num", "number-missing"), ("link", "link-missing")):
    lost = old[key] - new[key]
    if lost:
        out.append("fidelity-%s %s" % (kind, show(lost, "-")))
print("\n".join(out)) if out else None
sys.exit(1 if out else 0)
' "$1" "$2"
}
