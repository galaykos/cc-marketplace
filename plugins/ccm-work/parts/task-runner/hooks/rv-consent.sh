#!/bin/bash
# PreToolUse on Write/Edit/MultiEdit/Bash in a registered (or just-closed) run: notes to the user and the model (never a decision) when a discretionary reduction is recorded (an rv-skip-*.json, nc-skip-*.json or reductions/*.json write, a redirect into rv-skip-/nc-skip-*.json, review-skip.sh or reduction-record.sh with --reason, negative-control.sh with --skip), or when a record a script or hook writes is written by hand (a Write, Edit or redirect, `>|` too, of rv-seen-, rv-agent-, rv-exempt- or range- into rv/, rt-lens- or rt-critic- into rt/, bg- into bg/, nc-pass- into nc/), and gate-pass.json or closed-run.json written into the run dir by a Write, Edit, redirect, tee, cp or mv, which close-run.sh writes. review-skip.sh --exempt is silent. An ask until 0.64.0.
# Misses: a record name held in a variable or a nested $(…), or its dir held in a variable set before the command, quoted alone ('rv'/) or entered by pushd; a redirect into reductions/; a write by tee, cp, mv or an interpreter (gate-pass.json and closed-run.json aside); either of those two in a dir held in a variable, by an interpreter or edited in place (sed -i); a marker line edited after registration. Fails open (allow, no note).
# Why, limits, history: rationale/derivations/plugin-task-runner.md § plugins/task-runner/hooks/rv-consent.sh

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
  tool=$(printf '%s' "$input" | jq -r '.tool_name // empty' 2>/dev/null)
  case "$tool" in Write | Edit | MultiEdit | Bash) ;; *) exit 0 ;; esac

  # Only inside a run, its sentinel read at the project root: an ask outside one trains the click-through it exists to prevent.
  cwd=$(printf '%s' "$input" | jq -r '.cwd // empty' 2>/dev/null)
  [ -n "$cwd" ] || exit 0
  root=$(cc_state_root "$cwd") || exit 0
  tr=$(tr_state_dir "$root")
  [ -r "$tr/active-run.json" ] || [ -r "$tr/closed-run.json" ] || exit 0

  blob=$(printf '%s' "$input" | jq -r '.tool_input // {} | tostring' 2>/dev/null)
  discretionary=0; forged=""
  # Records a script or hook writes from its own process, so a tool call writing one wrote it by hand.
  made='(rv-seen|rv-agent|rv-exempt|range|rt-lens|rt-critic|bg|nc-pass)'
  # A record being written, or the recorder (which never names the file) run with a reason; `grep` or `rm` of a record is neither.
  case "$tool" in
    Write | Edit | MultiEdit)
      fp=$(printf '%s' "$input" | jq -r '.tool_input.file_path // empty' 2>/dev/null)
      case "$fp" in *rv-skip-*.json | *nc-skip-*.json | */reductions/*.json) discretionary=1 ;; esac
      case "$fp" in */rv/rv-seen-*.json | */rv/rv-agent-*.json | */rv/rv-exempt-*.json | */rv/range-*.json | \
                    */rt/rt-lens-*.json | */rt/rt-critic-*.json | */bg/bg-*.json | */nc/nc-pass-*.json | \
                    */task-runner/gate-pass.json | */task-runner/closed-run.json) forged=${fp##*/} ;; esac
      ;;
    Bash)
      cmdline=$(printf '%s' "$input" | jq -r '.tool_input.command // empty' 2>/dev/null)
      if printf '%s' "$cmdline" | grep -qE '(review-skip|reduction-record)\.sh' &&
         printf '%s' "$cmdline" | grep -q -- '--reason'; then
        discretionary=1
      fi
      printf '%s' "$cmdline" | grep -q 'negative-control\.sh' && printf '%s' "$cmdline" | grep -qE -- '(^|[[:space:]])--skip[[:space:]]' && discretionary=1
      # Any expansion can build the record name, so it runs to `.json` short of a pipe or separator outside a $(…) or backtick span.
      span='([^|;&]|\$\([^)]*\)|`[^`]*`)*'
      printf '%s' "$cmdline" | grep -qE ">[|]?[[:space:]]*${span}(rv|nc)-skip-${span}\\.json" && discretionary=1
      # A redirect TARGET only (no unquoted space), each record kind in its own dir as the Write branch pairs them.
      tspan='([^|;&[:space:]]|\$\([^)]*\)|`[^`]*`|"[^"]*")*'
      here=$(printf '%s' "$cmdline" | grep -oE "(^|[;&|({[:space:]])cd[[:space:]]+[\"']?[^;&|[:space:]\"')]+" | tail -1 |
        sed -E "s/^.*cd[[:space:]]+[\"']?//")
      here=${here:-$cwd}; here=${here%/}
      alt=""
      for d in rv rt bg nc; do
        case "$d" in rv) k='(rv-seen|rv-agent|rv-exempt|range)' ;; rt) k='(rt-lens|rt-critic)' ;; bg) k='bg' ;; *) k='nc-pass' ;; esac
        # The dir may be a variable this command sets (RV=…/rv), and a bare name lands in the last `cd`'s dir, else the payload cwd.
        vars=$(printf '%s' "$cmdline" | grep -oE "(^|[^[:alnum:]_\$])[A-Za-z_][A-Za-z0-9_]*=[\"']?(([^;&|[:space:]']|\\$\\([^)]*\\)|\`[^\`]*\`)*/)?${d}/?[\"']?([;&|[:space:]]|\$)" |
          sed -E 's/^[^A-Za-z_]//; s/=.*//' | paste -sd'|' -)
        at=$d; [ -z "$vars" ] || at="(${d}|\\\$\\{?(${vars})\\}?[\"']?)"
        at="(${tspan}/)?${at}/+(\\./)*"
        [ "${here##*/}" != "$d" ] || at="(${at}|(\\./)*)"
        alt="${alt}${alt:+|}${at}${k}"
      done
      forged=$(printf '%s' "$cmdline" | grep -oE ">[|]?[[:space:]]*[\"']?(${alt})-${tspan}\\.json" | head -1 |
        grep -oE "${made}-[^/]*\\.json" | tail -1)
      # close-run.sh's two files: a redirect into one, or one as the last operand of tee, cp or mv (or copied or moved by that
      #   name into the dir), in a path through task-runner/ (or bare, from that dir), the way run.md step 4 had the model write the pass and rename the run file before 0.68.13.
      if [ -z "$forged" ]; then
        tdir="([^|;&[:space:]\"']*/)?task-runner"; end="[\"']?([[:space:];&|)]|\$)"
        trp="[\"']?(${tdir}/+(\\./)*)"
        [ "${here##*/}" != task-runner ] || trp="[\"']?((${tdir}/+)?(\\./)*)"
        forged=$(printf '%s' "$cmdline" | grep -oE ">[|]?[[:space:]]*${trp}(gate-pass|closed-run)\\.json${end}|(^|[;&|({[:space:]])(tee|cp|mv)[[:space:]]([^;&|]*[[:space:]])?${trp}(gate-pass|closed-run)\\.json[\"']?([[:space:]]*($|[;&|)])|[[:space:]]+[0-9]*>)|(^|[;&|({[:space:]])(cp|mv)[[:space:]]([^;&|]*[/[:space:]])?(gate-pass|closed-run)\\.json[\"']?[[:space:]]+[\"']?${tdir}/?[\"']?[[:space:]]*($|[;&|)])" |
          head -1 | grep -oE '(gate-pass|closed-run)\.json' | tail -1)
      fi
      ;;
  esac
  [ "$discretionary" -eq 1 ] || [ -n "$forged" ] || exit 0

  # The writer to run instead, by record kind.
  fmsg=""
  if [ -n "$forged" ]; then
    case "$forged" in
      rv-seen-* | rv-agent-*) via="rv-observe.sh writes it when a reviewer dispatch carries RV-CARD: <id>, so dispatch the review" ;;
      range-*) via="rv-observe.sh writes it when the /ccm-code:review call carries RV-RANGE: <HEAD12>, so run that review" ;;
      rt-lens-* | rt-critic-*) via="rv-observe.sh writes it when a red-team dispatch carries RT-LENS: or RT-CRITIC:, so dispatch the panel" ;;
      rv-exempt-*) via="review-skip.sh --exempt writes it, so run that script" ;;
      nc-pass-*) via="negative-control.sh --verify writes it when the card's test fails without the change, so run that script" ;;
      gate-pass.json) via="close-run.sh writes it once the suite receipt, the behavioral-gate verdict, park-check and coverage-close hold for HEAD, with the card counts it reads from the index, so run that script (run.md step 4)" ;;
      closed-run.json) via="close-run.sh renames active-run.json to it after writing gate-pass.json, so run that script (run.md step 4)" ;;
      *) via="behavioral-gate.sh writes it for the HEAD it judged, so run the gate" ;;
    esac
    fmsg=$(printf 'a hand-written %s. The completion gate counts this record as evidence that its step ran, and %s. A step the user agreed to leave out is recorded with review-skip.sh or reduction-record.sh --reason, or negative-control.sh --skip, which the completion report must name.' "$forged" "$via")
  fi
  if [ "$discretionary" -eq 0 ]; then
    msg="ccm-work: noted, not blocked — $fmsg"
    jq -cn --arg m "$msg" \
      '{systemMessage:$m,hookSpecificOutput:{hookEventName:"PreToolUse",additionalContext:$m}}' 2>/dev/null
    exit 0
  fi

  # `tostring` backslash-escapes inner quotes; unescape only those, or a Windows path or regex in the shown reason is mangled.
  flat=$(printf '%s' "$blob" | sed 's/\\"/"/g')

  # The reduction's own command, from the separator before its quoted --reason or --skip to the one after, a separator inside
  #   quotes or $(…) not counting: a chained exemption or control names another card. Bash's raw command keeps its newlines.
  src=$flat; [ "$tool" != Bash ] || src=$cmdline
  seg=$(printf '%s' "$src" | awk '
    # sep(s, from, to, first): the first (first=1) or last top-level ; & | or newline in s[from..to], 0 when none
    function sep(s, from, to, first,   i, c, q, d, last) {
      q = ""; d = 0; last = 0
      for (i = from; i <= to; i++) {
        c = substr(s, i, 1)
        if (q == Q1) { if (c == Q1) q = ""; continue }
        if (c == "\\") { i++; continue }
        if (q == "`") { if (c == "`") q = ""; continue }
        if (c == "$" && substr(s, i + 1, 1) == "(") { d++; i++; continue }
        if (d > 0) { if (c == "(") d++; else if (c == ")") d--; continue }
        if (q == "\"") { if (c == "\"") q = ""; continue }
        if (c == Q1 || c == "\"" || c == "`") { q = c; continue }
        if (c == ";" || c == "&" || c == "|" || c == "\n") { if (first) return i; last = i }
      }
      return last
    }
    { s = s (NR > 1 ? "\n" : "") $0 }
    END {
      Q1 = sprintf("%c", 39)
      if (!match(s, "--(reason|skip) *(\"[^\"]*\"|" Q1 "[^" Q1 "]*" Q1 ")")) { printf "%s", s; exit }
      b = sep(s, 1, RSTART - 1, 0) + 1; e = sep(s, RSTART + RLENGTH, length(s), 1)
      if (e == 0) e = length(s) + 1
      printf "%s", substr(s, b, e - b)
    }')
  [ -n "$seg" ] || seg=$flat
  # The id class takes `$ { } :` so a shell-built id such as `bg-${H:0:12}` is shown as written.
  idre='[a-zA-Z0-9._{}:$-]{1,64}'
  card=$(printf '%s' "$seg" | grep -oE -- "--(card|id) *\"?$idre" | head -1 | sed -E 's/^--(card|id) *"?//')
  [ -n "$card" ] || card=$(printf '%s' "$flat" | grep -oE "(rv|nc)-skip-$idre" | head -1 | sed -E 's/^(rv|nc)-skip-//; s/\.json$//')
  [ -n "$card" ] || card=$(printf '%s' "$flat" | grep -oE -- "--(card|id) *\"?$idre" | head -1 | sed -E 's/^--(card|id) *"?//')
  [ -n "$card" ] || card="(unnamed)"

  # {1,201}: BSD grep rejects an interval above 255, silently here. No closing quote, so a long reason is cut at 200, not lost.
  reason=$(printf '%s' "$seg" | grep -oE -- "--(reason|skip) *\"[^\"]{1,201}|--(reason|skip) *'[^']{1,201}" | head -1 |
    sed -E "s/^--(reason|skip) *[\"']//")
  [ "${#reason}" -le 200 ] || reason="${reason:0:200}…"
  [ -n "$reason" ] || reason="no reason given in the command"

  what="the reviewer pass for card"
  printf '%s' "$seg" | grep -q 'reduction-record\.sh' && what="a declared step for"
  # A hand-written nc-skip counts as a control but files no reduction, the record the completion gate makes the report name.
  how="the completion report must still disclose it."
  if printf '%s' "$seg" | grep -qE 'negative-control\.sh|nc-skip-'; then
    what="the negative control for card"
    if printf '%s' "$seg" | grep -q 'negative-control\.sh'; then
      how="the completion report must name nc-$card and why."
    else
      how="a hand-written nc-skip files no nc-$card reduction, so record the skip with negative-control.sh --skip instead; the completion report must name nc-$card and why."
    fi
  fi
  # A redirect into an nc-skip chained after another reduction is a second skip the note must not drop; a read of one is not.
  ncs=""
  [ "$tool" != Bash ] || ncs=$(printf '%s' "$cmdline" | grep -oE ">[|]?[[:space:]]*${span}nc-skip-${span}\\.json" | grep -oE "nc-skip-$idre" | head -1 |
    sed -E 's/^nc-skip-//; s/\.json$//')
  if [ -n "$ncs" ] && ! printf '%s' "$seg" | grep -q 'nc-skip-'; then
    fmsg="${fmsg:+$fmsg

Also }a hand-written nc-skip-$ncs.json, which files no nc-$ncs reduction: record that skip with negative-control.sh --skip instead; the completion report must name nc-$ncs and why."
  fi
  # A note, not a permission ask: an ask idled hands-off runs 1.5-9.5 h (rationale/session-retro-2026-11-05.md, issue 2). The question itself
  # goes to the user before the record, and this line says so to a model that recorded first.
  msg=$(printf 'ccm-work: noted, not blocked — leaving out %s %s. Reason: %s\n\nLeaving a check out is the user'"'"'s choice, so this record needs their answer in this conversation (a hands-off mode they typed for this request counts). Without it, remove the record and ask them: what skipping saves and what stays unchecked. With nobody there, run the check or leave the run open. With their answer, %s' "$what" "$card" "$reason" "$how")
  [ -z "$fmsg" ] || msg="$msg

Also $fmsg"
  jq -cn --arg m "$msg" \
    '{systemMessage:$m,hookSpecificOutput:{hookEventName:"PreToolUse",additionalContext:$m}}' 2>/dev/null
} 2>/dev/null
exit 0
