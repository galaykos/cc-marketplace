#!/bin/bash
# PreToolUse on writes to a .github/workflows/ file or a .github/actions/*/action.yml (Write, Edit, MultiEdit, Bash heredoc/echo): denies a privileged-trigger checkout of PR code (head, merge_commit_sha, refs/pull/N/*), judged for an Edit on the file as the edit leaves it and only when the edit adds it, and a PR-author ${{ github.event.* }} field in a run: step. Fail-open; CC_WORKFLOW_GUARD=off disables; unset, /config cc_workflow_guard decides.
# Misses what workflow-audit.sh only warns on; text piped to a command that writes no file (`yq eval - <<EOF`); a Bash append (`>>`) completing a rule-1 trigger; a rule-1 shape the file held before an Edit (workflow-audit.sh reports it); a field an Edit adds inside an existing multi-line run: block (rule 2 reads the new text alone); PR code fetched by a run: step (`gh pr checkout`, `git fetch origin pull/N/head`) or a ref passed through env:, outputs or a variable; on echo, a flag or extra space before the quote, `printf '%s\n' '…'` (format first), a run line holding `<<`, an escaped or multi-line echo (`echo -e`, `$'…'`), a quoted string spanning lines; interpreter writes, cp/mv/install, `sed -i`/`perl -i`, `{ …; } > f`, a path in a variable or relative to a `cd` or a cwd under .github/, a here-string, a second heredoc on one line, printf format substitution, tee's later targets; an action.yml elsewhere, a composite shelling out to a script.
# Why, limits, history: rationale/derivations/plugin-devops.md § plugins/devops/hooks/workflow-guard.sh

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

# Shared block templates/blocks/bash-write-chunks.md — edit there, re-paste byte-for-byte.
# Why, limits, history: rationale/derivations/templates-and-blocks.md § templates/blocks/bash-write-chunks.md
# cc_bash_write_chunks <command> prints a \036 + WRITER line, then the text as written, per heredoc body and echo/printf
# argument list, any `> file` redirect kept (never anchor a match); the caller resolves WRITER with cc_bash_write_targets.
# mask() repeats the one in cc_bash_write_targets: a byte-locked block's awk program cannot call another block's functions.
# Misses: `{ echo …; } > f`, here-strings, printf's substituted output, a string or `\` continuation spanning lines,
# two heredocs on one line, text after a `&` inside `$(( ))`/`${ }`.
cc_bash_write_chunks() {
  printf '%s\n' "$1" | awk '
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
    function trim(s) { sub(/^[ \t]+/, "", s); sub(/[ \t]+$/, "", s); return s }
    function echo_args(p, mp,   i, st, seg, out) {
      out = ""; st = 1
      for (i = 1; i <= length(mp) + 1; i++) {
        if (i > length(mp) || substr(mp, i, 1) == "|") {
          seg = substr(mp, st, i - st)
          if (match(seg, /^[ \t]*(echo|printf)[ \t]/)) out = out substr(p, st + RLENGTH, i - st - RLENGTH) "\n"
          st = i + 1
        }
      }
      return out
    }
    inbody { if (trim($0) == term) inbody = 0; else print; next }
    {
      line = $0; m = mask(line); st = 1; opener = ""
      for (i = 1; i <= length(m) + 1; i++) {
        c = substr(m, i, 1); c2 = substr(m, i, 2)
        if (i > length(m) || c == ";" || c2 == "||" || c == "&" && c2 != "&>" && substr(m, i - 1, 1) !~ /[<>|]/) {
          if (i > st) {
            p = substr(line, st, i - st); mp = substr(m, st, i - st)
            a = echo_args(p, mp)
            if (a != "") printf "\036%s\n%s", p, a
            if (opener == "" && match(mp, /(^|[^<])<<-?[ \t]*["\047]?[A-Za-z_][A-Za-z0-9_]*/)) {
              t = substr(p, RSTART, RLENGTH)
              sub(/^[^<]*<<-?[ \t]*["\047]?/, "", t); sub(/^\\/, "", t); sub(/[^A-Za-z0-9_].*$/, "", t)
              if (t != "") { opener = p; term = t }
            }
          }
          if (c2 == "&&" || c2 == "||") i++
          st = i + 1
        }
      }
      if (opener != "") { printf "\036%s\n", opener; inbody = 1 }
    }'
}

# A composite action's run: steps execute with the calling workflow's token, so rule 2 applies there; rule 1 has no on: to read.
in_scope() {
  case "$1" in
    */.github/workflows/*.yml|*/.github/workflows/*.yaml|.github/workflows/*.yml|.github/workflows/*.yaml) return 0 ;;
    */.github/actions/*/action.yml|*/.github/actions/*/action.yaml|.github/actions/*/action.yml|.github/actions/*/action.yaml) return 0 ;;
  esac
  return 1
}

# Status 0 when $text has a privileged trigger and a ref: naming PR code (head, merge commit, refs/pull/N/*).
# The trigger as a mapping key, a list item, or a scalar/flow value of on: (`on: x`, `on: [a, x]`, `on: {x: {}}`).
priv_trigger='^[[:space:]]*(-[[:space:]]*|,[[:space:]]*|\[[[:space:]]*)?["'"'"']?(pull_request_target|workflow_run)["'"'"']?[[:space:]]*([:,}]|\]|#|$)|^[[:space:]]*["'"'"']?on["'"'"']?[[:space:]]*:[^#]*[^A-Za-z0-9_](pull_request_target|workflow_run)([^A-Za-z0-9_-]|$)'
untrusted_checkout() {
  printf '%s' "$text" | grep -qE "$priv_trigger" \
    && printf '%s' "$text" | grep -qE '^[[:space:]]*ref:[^#]*(\$\{\{[^}]*github\.(head_ref|event\.(pull_request\.(head|merge_commit_sha)|workflow_run\.(head|pull_requests\[[0-9]*\]\.head)))|refs/pull/)'
}
checkout_reason="ccm-code blocked this write: the workflow checks out the pull request's code under pull_request_target or workflow_run, which runs it with the repository's secrets and a write token. Two ways out, and the user picks: build the PR under pull_request, where a fork's job gets no secrets, or keep the trigger, check out the base ref and treat the PR tree as data, so the PR's code never runs. Ask them."

# Reads $text; sets $reason, empty when neither shape is present.
judge_workflow() {
  reason=""

  # 1. Untrusted checkout under a privileged trigger.
  if untrusted_checkout; then reason=$checkout_reason; fi

  # 2. Matched by leaf: base.sha and number are GitHub-generated and safe; denying them would fire on ordinary CI.
  if [ -z "$reason" ]; then
    if printf '%s' "$text" | awk '
        /^[[:space:]]*-?[[:space:]]*run:/ { inrun=1 }
        inrun && /\$\{\{[[:space:]]*github\.(head_ref|event\.(pull_request\.(title|body|head\.(ref|label))|issue\.(title|body)|comment\.body|review\.body|discussion\.(title|body)|head_commit\.(message|author\.(name|email))))/ { found=1 }
        /^[[:space:]]*(uses|with|env|if|name):/ { inrun=0 }
        END { exit !found }
      '; then
      reason="ccm-code blocked this write: a run: step puts a \${{ github.event.* }} field a pull-request author controls (title, body, branch name, commit message) straight into the shell, where it runs as code. Pass it through env: and reference \"\$VAR\" in the script."
    fi
  fi
}
{
  input=$(cat)
  [ "$(cc_option CC_WORKFLOW_GUARD on)" = "off" ] && exit 0
  command -v jq >/dev/null 2>&1 || exit 0
  tool=$(printf '%s' "$input" | jq -r '.tool_name // empty' 2>/dev/null) || exit 0
  case "$tool" in Write|Edit|MultiEdit|Bash) ;; *) exit 0 ;; esac

  reason=""
  if [ "$tool" = Bash ]; then
    cmd=$(printf '%s' "$input" | jq -r '.tool_input.command // empty' 2>/dev/null) || exit 0
    [ -n "$cmd" ] || exit 0
    [ -n "$(cc_bash_write_targets "$cmd")" ] || exit 0
    n=0; keep=0; sep=$(printf '\036')
    while IFS= read -r l; do
      case "$l" in
        "$sep"*)
          tgt=$(cc_bash_write_targets "${l#?}" | head -n 1)
          if [ -n "$tgt" ]; then
            n=$((n + 1)); ctgt[$n]=$tgt; ctext[$n]=""; keep=1
            case "${l#?}" in *'<<'*) cheredoc[$n]=1 ;; *) cheredoc[$n]=0 ;; esac
          else keep=0; fi ;;
        *) [ "$keep" = 1 ] && ctext[$n]="${ctext[$n]}$l
" ;;
      esac
    done <<EOF_C
$(cc_bash_write_chunks "$cmd")
EOF_C
    i=0
    while [ "$i" -lt "$n" ] && [ -z "$reason" ]; do
      i=$((i + 1))
      in_scope "${ctgt[$i]}" || continue
      file=${ctgt[$i]}; text=${ctext[$i]}
      # An echo/printf chunk is its arguments as written; both rules anchor at line start.
      [ "${cheredoc[$i]}" = 1 ] || text=${text#[\'\"]}
      judge_workflow
    done
  else
    file=$(printf '%s' "$input" | jq -r '.tool_input.file_path // empty' 2>/dev/null) || exit 0
    in_scope "$file" || exit 0
    text=$(printf '%s' "$input" | jq -r '
      [ .tool_input.content // empty,
        .tool_input.new_string // empty,
        ( .tool_input.edits // [] | map(.new_string // empty) | join("\n") )
      ] | join("\n")' 2>/dev/null) || exit 0
    [ -n "$text" ] || exit 0
    judge_workflow
    # An Edit's trigger line sits in the file, not the new text: judge rule 1 on the file as this call leaves it, deny only what it adds.
    case "$tool" in Edit|MultiEdit)
      if [ -z "$reason" ] && [ -f "$file" ]; then
        post=$(printf '%s' "$input" | jq -r --rawfile d "$file" '.tool_input | reduce ((.patch_hunks // .edits // [{old_string, new_string, replace_all}])[] | select((.old_string // "") != "")) as $e ($d;
          split($e.old_string) as $p | if ($p | length) < 2 then . elif $e.replace_all == true then $p | join($e.new_string // "")
          else $p[0] + ($e.new_string // "") + ($p[1:] | join($e.old_string)) end)' 2>/dev/null) || post=""
        text=$post
        if [ -n "$post" ] && untrusted_checkout; then
          text=$(cat -- "$file")
          untrusted_checkout || reason=$checkout_reason
        fi
      fi ;;
    esac
  fi

  [ -n "$reason" ] || exit 0
  # The message names a path the installer can type: this repository's plugins/ccm-code/parts/devops/ layout is not on their disk.
  auditroot="${CLAUDE_PLUGIN_ROOT:-$(cd "$(dirname "$0")/.." 2>/dev/null && pwd)}"
  reason="$reason (file: $file) Full report: bash \"${auditroot}/scripts/workflow-audit.sh\"."
  reason="$reason CC_WORKFLOW_GUARD=off turns this check off."

  jq -cn --arg r "$reason" \
    '{hookSpecificOutput:{hookEventName:"PreToolUse",permissionDecision:"deny",permissionDecisionReason:$r}}' 2>/dev/null
  exit 0
} 2>/dev/null
exit 0
