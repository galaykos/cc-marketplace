#!/usr/bin/env bash
# close-run.sh [--session <id>] [--check] — closes the registered run at run.md step 4: counts the cards through card-status.sh, runs coverage-close.sh and park-check.sh, checks the suite receipt (check-receipt.sh check --name suite) and bg/bg-<HEAD>.json, then writes gate-pass.json (closed_by close-run.sh, the counts, coverage and its not_delivered criteria), renames active-run.json to closed-run.json, clears the session's phase and prints run-cost.sh's line with the lines the closing report copies. --check, before the review and the gates, checks the index alone and changes nothing. Exit 0 closed (again: refreshed), 1 not closable yet (each line printed, a pass at HEAD removed, a closed-run.json active again), 2 usage, no run, another HEAD's, branch's or session's.
# Misses: a card marked done whose work is not done, a suite command that is not the whole suite, a suite still running (a behavioral gate still running is seen), a gate-pass.json written by hand with closed_by (rv-consent.sh notes the write), the range review and the per-card records (candor's clause 4 reads them), C6's out-of-scope list.
# Why, limits, history: rationale/derivations/plugin-task-runner.md § plugins/task-runner/scripts/close-run.sh
set -uo pipefail

PROG=close-run
die() { printf '%s: %s\n' "$PROG" "$1" >&2; exit 2; }
here=$(cd "$(dirname "$0")" && pwd)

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
# gate_running: the PID of a behavioral-gate.sh still running on HEAD, from bg/running.pid (PID, HEAD, deadline), as candor's bg_running judges it.
gate_running() {
  local f="$TR/bg/running.pid" pid="" sha="" dl="" p
  [ -r "$f" ] || return 1
  { read -r pid || :; read -r sha || :; read -r dl || :; } < "$f"
  [ "$sha" = "$HEAD" ] || return 1
  case "$pid" in '' | *[!0-9]*) return 1 ;; esac
  case "$dl" in '' | *[!0-9]*) ;; *) [ "$(date +%s)" -lt "$dl" ] || return 1 ;; esac
  if [ ! -d /proc/self ]; then kill -0 "$pid" 2>/dev/null && printf '%s' "$pid"; return; fi
  grep -qsE 'behavioral-gat[e]\.sh' "/proc/$pid/cmdline" && { printf '%s' "$pid"; return 0; }
  # A sandbox records its own namespace's PID: any behavioral-gate.sh working under this repo counts.
  for p in $(grep -lsE 'behavioral-gat[e]\.sh' /proc/[0-9]*/cmdline 2>/dev/null); do
    case "$(readlink "${p%/cmdline}/cwd" 2>/dev/null)/" in "$ROOT"/*) printf '%s' "$pid"; return 0 ;; esac
  done
  return 1
}
# newer <a> <b>: a is newer than b; -nt reads whole seconds under bash 3.2, so find decides a tie, as candor's gate.sh does.
newer() { [ "$1" -nt "$2" ] || { ! [ "$2" -nt "$1" ] && [ -n "$(find -L "$1" -prune -newer "$2" 2>/dev/null)" ]; }; }

SESSION=""; CHECK=0
while [ $# -gt 0 ]; do
  case "$1" in
    --session) [ $# -ge 2 ] || die "--session needs a value"; SESSION=$2; shift 2 ;;
    --check) CHECK=1; shift ;;
    -h | --help) sed -n '2,3p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) die "usage: close-run.sh [--session <id>] [--check]" ;;
  esac
done
command -v jq >/dev/null 2>&1 || die "jq is not installed, so the run record cannot be read"
TOP=$(git rev-parse --show-toplevel 2>/dev/null) || die "not inside a git work tree"
ROOT=$(cd "$TOP" && pwd -P)
HEAD=$(git -C "$ROOT" rev-parse -q --verify HEAD 2>/dev/null) || die "no commit at HEAD"
H12=${HEAD:0:12}
TR=$(tr_state_dir "$ROOT"); TREL=${TR#"$ROOT"/}
SENT="$TR/active-run.json"; CLOSED="$TR/closed-run.json"; GP="$TR/gate-pass.json"
# The host's id for this session, as register-run.sh records the owner, else --session's (a substituted command line).
OWNER=${CLAUDE_CODE_SESSION_ID:-$SESSION}
case "$OWNER" in *[!A-Za-z0-9._-]*) OWNER="" ;; esac
[ -n "$SESSION" ] || SESSION=$OWNER

# The run to close: active-run.json, else a closed-run.json candor's clause 4 still holds (no other session's, the gate pass at
#   HEAD or absent): one this script closed is closed again, one renamed by hand is closed here.
SRC=$SENT; again=0; hand=0
if [ ! -f "$SENT" ]; then
  [ -f "$CLOSED" ] || die "no registered run: $TREL/active-run.json does not exist; register-run.sh registers one"
  was=$(jq -r 'if type == "object" then .head // "" else "" end' "$GP" 2>/dev/null) || was=""
  by=$(jq -r 'if type == "object" then .closed_by // "" else "" end' "$GP" 2>/dev/null) || by=""
  cown=$(jq -r 'if type == "object" then .session_id // "" else "" end' "$CLOSED" 2>/dev/null) || cown=""
  if { [ -z "$was" ] || [ "$was" = "$HEAD" ]; } && { [ -z "$cown" ] || [ -z "$OWNER" ] || [ "$cown" = "$OWNER" ]; }; then
    SRC=$CLOSED; again=1
    [ "$by" = close-run.sh ] || hand=1
  else
    die "no active run: $TREL/closed-run.json is left from a run closed at ${was:-an unrecorded commit}$([ -z "$cown" ] || printf ' by session %s' "$cown"), not by this session at $H12, so there is nothing to close. register-run.sh deletes it when it registers the next run; delete it if that run is abandoned"
  fi
fi
jq -e 'type == "object"' "$SRC" >/dev/null 2>&1 || die "$TREL/${SRC##*/} is not a JSON object, so the run cannot be read"
field() { jq -r --arg k "$1" '.[$k] // "" | strings' "$SRC" 2>/dev/null; }
SLUG=$(field slug); SLUG=${SLUG:-run}
owner=$(field session_id)
[ -z "$owner" ] || [ -z "$OWNER" ] || [ "$owner" = "$OWNER" ] ||
  die "the run $SLUG was registered by session $owner, not this one ($OWNER): run register-run.sh with its --index from this session to take it over (it keeps the run's records), then close-run.sh again"
run_branch=$(field branch)
cur=$(git -C "$ROOT" symbolic-ref -q HEAD 2>/dev/null) && cur=${cur#refs/heads/} || cur=HEAD
[ -z "$run_branch" ] || [ "$run_branch" = "$cur" ] ||
  die "the run $SLUG was registered on branch $run_branch and HEAD is on $cur: check out $run_branch to close it"

blockers=""; notes=""
block() { blockers="$blockers- $1
"; }
note() { notes="$notes$1
"; }

IDX_REL=$(field index_path); IDX=""
total=0; ndone=0; nparked=0; nskipped=0; cov_state=no-index; cov_note=""; nd_lines=""; nd_json='[]'; skip_lines=""; park_lines=""
if [ -n "$IDX_REL" ]; then
  case "$IDX_REL" in /*) IDX=$IDX_REL ;; *) IDX="$ROOT/$IDX_REL" ;; esac
  CS="$here/card-status.sh"
  if [ ! -f "$IDX" ]; then
    block "index: $IDX_REL, the run's index, is gone, so its cards cannot be counted: restore it, then run close-run.sh again"
  else
    # One row per card: <id> TAB <status word, else -> TAB <cell>, from card-status.sh's classifier.
    rows=$(bash "$CS" --index "$IDX" --list --words 2>/dev/null); lrc=$?
    statuses=$(bash "$CS" --statuses 2>/dev/null) || statuses=""
    if [ "$lrc" = 2 ]; then
      # A card-status.sh with no --words: its --list, read with the same word rule.
      [ -n "$statuses" ] || statuses=$(sed -n 's/^STATUSES="\(.*\)"$/\1/p' "$CS" 2>/dev/null)
      rows=$(bash "$CS" --index "$IDX" --list 2>/dev/null); lrc=$?
      [ "$lrc" != 0 ] || rows=$(printf '%s\n' "$rows" | STATUSES="$statuses" LC_ALL=C awk '
        function word(s,   lo, fw, nx) {
          lo = tolower(s); if (!match(lo, /^[a-z_]+/)) return ""
          fw = substr(lo, 1, RLENGTH); nx = substr(lo, RLENGTH + 1, 1)
          if (nx != "" && nx !~ /[ \t(:]/) return ""
          return index(" " ENVIRON["STATUSES"] " ", " " fw " ") ? fw : ""
        }
        { t = index($0, "\t"); if (!t) next; c = substr($0, t + 1); w = word(c); print substr($0, 1, t - 1) "\t" (w == "" ? "-" : w) "\t" c }')
    fi
    case "$lrc" in
      0) ;;
      1) block "index: $IDX_REL has no card table (a Card or # column and a Status column), so its cards cannot be counted: fix the table, then run close-run.sh again" ;;
      *) block "index: card-status.sh --list failed (exit $lrc) on $IDX_REL, so no card was counted" ;;
    esac
    if [ "$lrc" = 0 ] && [ -z "$rows" ]; then
      block "index: $IDX_REL's card table has no numbered card row: number its Card column with digits (01, 02), or add the cards, then run close-run.sh again"
      lrc=1
    fi
    words=$(printf '%s' "$statuses" | sed 's/ /, /g')
    if [ "$lrc" = 0 ]; then
      counts=$(printf '%s\n' "$rows" | awk -F'\t' 'NF >= 3 { t++; if ($2 == "done") d++; else if ($2 == "parked") p++; else if ($2 == "skipped") s++ }
        END { printf "%d %d %d %d", t, d, p, s }')
      read -r total ndone nparked nskipped <<EOF
$counts
EOF
      # A cell with no status word, or a card still open, keeps the run from closing; the line names the card-status.sh call.
      while IFS="$(printf '\t')" read -r id w cell; do
        [ -n "$id" ] || continue
        case "$w" in
          done | parked | skipped) ;;
          -) block "status: card $id: \"$cell\" opens with no status word ($words), so it is not done: write its true status with card-status.sh --index $IDX_REL --card $id --to <word>, then run close-run.sh again, which runs coverage-close again" ;;
          *) block "open: card $id is $w: finish it, park it with its reason or, when the user dropped it, skip it with card-status.sh, then run close-run.sh again" ;;
        esac
        case "$w" in
          skipped) d=$(printf '%s' "$cell" | sed -E 's/^[Ss][Kk][Ii][Pp][Pp][Ee][Dd][[:space:]]*((—|:|-)+[[:space:]]*)?//; s/^\(([^()]*)\)$/\1/')
                   skip_lines="${skip_lines}Skipped: $id — ${d:-no reason in the index}
" ;;
          parked) park_lines="${park_lines}Parked: $id — $cell
" ;;
        esac
      done <<EOF
$rows
EOF
    fi

    # coverage-close: 0 and 1 print the criterion lines (1 with missing:, partial: or status:), 3 means it could not read the
    #   index's tables (no ## Coverage, no card table, card-status.sh failing): coverage is then not checked, and the close says why.
    cerr=$(mktemp "${TMPDIR:-/tmp}/close-run.XXXXXX") || die "cannot make a temp file"
    cout=$(bash "$here/coverage-close.sh" --index "$IDX" 2>"$cerr"); crc=$?
    why=$(sed -n '$p' "$cerr" | sed 's/^coverage-close: //'); rm -f "$cerr"
    case "$crc" in
      0 | 1)
        cov_state=checked
        nd_lines=$(printf '%s\n' "$cout" | grep -E '^(missing|partial|uncovered): ' || true)
        nd_json=$(printf '%s\n' "$nd_lines" | sed -E '/^$/d; s/^(missing|partial|uncovered): //;
          s/ — no covering card is done \(.*$//; s/ — [0-9]+ of [0-9]+ covering cards done \(.*$//' | jq -R . | jq -sc .) || nd_json='[]'
        ;;
      3) cov_state=not-checked; cov_note=${why:-coverage-close.sh exited 3} ;;
      *) block "coverage-close: coverage-close.sh exited $crc${why:+ ($why)}, so the success criteria were not checked" ;;
    esac

    # park-check: unclassified: and split-orphan: lines keep the run open (status: lines are named above, once per card).
    pout=$(bash "$here/park-check.sh" --index "$IDX" 2>&1); prc=$?
    case "$prc" in
      0) ;;
      1) while IFS= read -r l; do
           case "$l" in
             unclassified:*) block "$l: make its smallest step and run its verify now, then park it with what that showed (card-status.sh --reason evidence|misspec|needs-user|split|guard), or close it" ;;
             split-orphan:*) block "$l: fix the index, then run close-run.sh again" ;;
           esac
         done <<EOF
$pout
EOF
         ;;
      *) [ "$lrc" != 0 ] || block "park-check: park-check.sh exited $prc ($(printf '%s' "$pout" | sed -n '$p')), so the parked cards were not checked" ;;
    esac
  fi
fi

if [ "$CHECK" = 1 ]; then
  if [ -n "$blockers" ]; then printf '%s: the run %s cannot close yet (the index alone was checked). Fix each line first:\n%s' "$PROG" "$SLUG" "$blockers"
  elif [ -n "$IDX_REL" ]; then printf '%s: the index of %s is ready to close: %s cards — %s done, %s parked, %s skipped.\n' "$PROG" "$SLUG" "$total" "$ndone" "$nparked" "$nskipped"
  else printf '%s: the run %s has no taskmaster index, so there is nothing to check here.\n' "$PROG" "$SLUG"; fi
  [ "$cov_state" != not-checked ] || [ -z "$cov_note" ] || printf 'Coverage: not checked — %s.\n' "$cov_note"
  [ -z "$nd_lines" ] || { printf 'Not delivered so far:\n'; printf '%s\n' "$nd_lines" | sed '/^$/d; s/^/- /'; }
  [ -z "$blockers" ]; exit
fi

sout=$(cd "$ROOT" && bash "$here/check-receipt.sh" check --name suite 2>&1); src=$?
if [ "$src" = 0 ]; then note "Suite: $(printf '%s' "$sout" | sed -n '1s/^fresh: //p')"
else block "suite: $(printf '%s' "$sout" | sed -n '$s/^stale: //p'): run the whole suite at this commit through check-receipt.sh run --name suite -- bash -c '<the whole suite>' (run.md step 4), then close-run.sh again"
fi
if [ -d "$TR/bg" ]; then
  rec="$TR/bg/bg-$HEAD.json"; v=""
  [ ! -f "$rec" ] || v=$(jq -r 'if type == "object" then .verdict // "" else "" end' "$rec" 2>/dev/null) || v=""
  case "$v" in covered | no-executable-surface) gpid="" ;; *) gpid=$(gate_running) || gpid="" ;; esac
  if [ -n "$gpid" ]; then
    block "behavioral gate: still running on HEAD $H12 (PID $gpid): wait for it to end, then run close-run.sh again; a second one would run beside it"
  elif [ ! -f "$rec" ]; then
    block "behavioral gate: no verdict record for HEAD $H12 ($TREL/bg/bg-<head>.json): run behavioral-gate.sh --isolate on the run's changed files after the last commit (run.md step 4), then close-run.sh again"
  else
    red="$TR/reductions/coverage-bg-$H12.json"
    case "$v" in
      covered | no-executable-surface) note "Behavioral gate: $v at $H12." ;;
      no-behavioral-coverage)
        if [ -f "$red" ] && newer "$red" "$SRC"; then
          r=$(jq -r '.reason // "" | strings' "$red" 2>/dev/null | tr '\n' ' ')
          note "Reduced: bg-$H12 — ${r:-no reason recorded} (behavioral gate: no-behavioral-coverage, no runner here)"
        else
          block "behavioral gate: no-behavioral-coverage at $H12: add tests a runner here runs, or, when a changed language has no runner in the project, record it with reduction-record.sh --kind coverage --id bg-$H12 --reason \"<which files, why no runner>\""
        fi ;;
      '') block "behavioral gate: $TREL/bg/bg-$HEAD.json names no verdict: run behavioral-gate.sh again" ;;
      *) block "behavioral gate: $v at $H12: fix what behavioral-gate.sh reports and run it again" ;;
    esac
  fi
else
  note "Behavioral gate: not checked — the run has no $TREL/bg/ directory (register-run.sh makes it), so behavioral-gate.sh wrote no verdict record."
fi

if [ -n "$blockers" ]; then
  printf '%s: the run %s cannot close at %s yet; no gate pass was written. Fix each line, then run close-run.sh again:\n%s' "$PROG" "$SLUG" "$H12" "$blockers"
  # A pass for HEAD no longer holds: an earlier close at this commit (reopened here) or one written by hand.
  if [ "$(jq -r '.head // ""' "$GP" 2>/dev/null)" = "$HEAD" ]; then
    rm -f "$GP" && printf '%s: removed %s/gate-pass.json, which named HEAD %s\n' "$PROG" "$TREL" "$H12"
  fi
  if [ "$again" = 1 ]; then
    mv -f "$CLOSED" "$SENT" && printf '%s: reopened the run: %s/closed-run.json is active-run.json again (its time kept)\n' "$PROG" "$TREL"
  fi
  exit 1
fi

# The pass carries the index's counts, whatever an earlier gate-pass.json at HEAD said.
if [ -n "$IDX_REL" ] && [ -f "$GP" ]; then
  said=$(jq -r --arg h "$HEAD" 'if type == "object" and .head == $h and has("cards_total") then "done=\(.cards_done | tojson) parked=\(.cards_parked | tojson) skipped=\(.cards_skipped // 0 | tojson) total=\(.cards_total | tojson)" else "" end' "$GP" 2>/dev/null) || said=""
  now="done=$ndone parked=$nparked skipped=$nskipped total=$total"
  [ -z "$said" ] || [ "$said" = "$now" ] || note "Counts: gate-pass.json said $said; the index has $now, and the pass now carries the index's."
fi
tmp=$(mktemp "$TR/.gate-pass.XXXXXX") || die "cannot write in $TREL"
trap 'rm -f "$tmp"' EXIT
if [ -n "$IDX_REL" ]; then
  jq -cn --arg h "$HEAD" --arg i "$IDX_REL" --argjson t "$total" --argjson d "$ndone" --argjson p "$nparked" --argjson s "$nskipped" \
    --arg c "$cov_state" --arg n "$cov_note" --argjson nd "$nd_json" \
    '{head:$h, closed_by:"close-run.sh", index_path:$i, cards_total:$t, cards_done:$d, cards_parked:$p, cards_skipped:$s,
      coverage:$c, not_delivered:$nd} + (if $n == "" then {} else {coverage_note:$n} end)' > "$tmp"
else
  jq -cn --arg h "$HEAD" '{head:$h, closed_by:"close-run.sh", coverage:"no-index", not_delivered:[]}' > "$tmp"
fi || die "cannot write $TREL/gate-pass.json"
mv -f "$tmp" "$GP" || die "cannot write $TREL/gate-pass.json"
if [ "$again" = 0 ]; then
  [ ! -e "$CLOSED" ] || note "Replaced $TREL/closed-run.json, left by an earlier run."
  mv -f "$SENT" "$CLOSED" || { rm -f "$GP"; die "cannot rename $TREL/active-run.json, so the gate pass was removed and the run is still active"; }
fi
[ "$hand" = 0 ] || note "Run file: $TREL/closed-run.json had been renamed without close-run.sh; its run is closed now."
if [ -n "$SESSION" ]; then
  bash "$here/phase.sh" clear --session "$SESSION" >/dev/null 2>&1 || note "Phase: phase.sh clear failed, so this session's build phase sentinel may remain."
else
  note "Phase: no session id (--session or CLAUDE_CODE_SESSION_ID), so no phase sentinel was cleared."
fi
cost=""; crc=127
[ ! -f "$here/run-cost.sh" ] || { cost=$(cd "$ROOT" && bash "$here/run-cost.sh" 2>/dev/null); crc=$?; cost=$(printf '%s\n' "$cost" | sed -n '1p'); }
[ -n "$cost" ] || cost="Process cost: unknown — run-cost.sh $([ "$crc" = 127 ] && echo 'is missing' || echo "printed nothing (exit $crc)")"

printf '%s: closed the run %s at %s%s: %s/gate-pass.json written, the run file is %s/closed-run.json.\n' "$PROG" "$SLUG" "$H12" \
  "$([ "$again" = 0 ] || [ "$hand" = 1 ] || printf ' again')" "$TREL" "$TREL"
printf 'Copy the lines below into the closing report as printed; candor'"'"'s Stop gate (0.18.4+) checks that the report names each undelivered criterion and skipped card.\n\n'
if [ -n "$IDX_REL" ]; then
  printf 'Cards: %s in %s — %s done, %s parked, %s skipped.\n' "$total" "$IDX_REL" "$ndone" "$nparked" "$nskipped"
  case "$cov_state" in
    checked) printf 'Coverage: checked against the index'"'"'s ## Coverage table; %s criteria not delivered.\n' "$(printf '%s' "$nd_json" | jq length)" ;;
    *) printf 'Coverage: not checked — %s. Nothing held this run to its success criteria.\n' "$cov_note" ;;
  esac
  if [ -n "$nd_lines" ]; then printf 'Not delivered:\n'; printf '%s\n' "$nd_lines" | sed '/^$/d; s/^/- /'; fi
  printf '%s' "$skip_lines$park_lines"
else
  printf 'Cards: no taskmaster index (an inline list); coverage not checked.\n'
fi
printf '%s' "$notes"
printf '%s\n' "$cost"
exit 0
