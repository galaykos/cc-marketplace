#!/usr/bin/env bash
# program.sh — the ccm-work's state machine, the ONLY writer of .cc-artifacts/overseer/program.json: every write seals its checksum in program.json.sum, and a state changed outside it is refused by the next write, accept, close or dispatch check (an O_EXCL lock file serialises two invocations).
# Gates: accept refuses `done` without the kind's evidence profile, files that exist, evidence newer than the last gated dispatch and recorded at the milestone branch's current tip, a gated dispatch, existing skill pins and, on a hands-off program, an ASSUMED decision row. Misses: that the evidence is true (a screenshot of the wrong page still passes; the acceptance reference says why); edits left uncommitted after the walk; a checksum forged with the state.
# Why, limits, history: rationale/derivations/plugin-overseer.md § plugins/overseer/scripts/program.sh (marketplace repository)

# Usage:
#   program.sh init --goal "<text>" --slug <slug> [--base <branch>] [--hands-off --reason "<why>"] [--foreign-session "<why>"] [--model opus|auto] [--budget-tokens <n>]
#                                            # refuses when this Claude session was opened in another project (exit 2) unless --foreign-session says why
#                                            # --model (default opus): the tier every dispatch may use — opus: nothing above opus; auto: judgment
#                                            # seats (reader, reviewer) may run at the session model (MODEL: inherit), workers stay at opus
#                                            # --hands-off: only when the user typed that flag; --reason quotes the request that carries it
#   program.sh hands-off on|off --reason "<why>"   # what the user said on resume: on quotes the typed flag, off the answer; a decisions.md row
#   program.sh relay --id mN                 # start mN in a clean conversation once this turn ends (hooks/relay.ts does it); exit 2 where the session cannot
#   program.sh budget --tokens <n>|off       # dispatch check refuses every dispatch once this session, with those that relayed to it, has spent <n> tokens;
#                                            # passes with a WARN when this session's spend cannot be read (no session id or transcript)
#   program.sh reseal --reason "<why>"       # after a deliberate edit of program.json outside program.sh: re-records its checksum, with a decisions.md row
#   program.sh status [--json]
#   program.sh next                          # first milestone not done/parked whose deps are done
#   program.sh resume                        # five plain lines ≤ 100 chars: program, now, next, last decision, open items; exit 0
#   program.sh milestone add --id <id> --title "<t>" --branch <b> [--depends a,b] [--kind <kind>] [--size S|M|L|XL] [--rigour lean|standard|adversarial]
#                                            # kinds: kinds.tsv (default feature) — its row also carries the EVIDENCE PROFILE accept demands:
#                                            #   `ui` (default): the nine browser kinds · `headless` (audit, library): tests + run-log, no screen to walk
#                                            # size (default M): only S may skip taskmaster for a direct worker
#                                            # rigour: how much adversarial scrutiny the milestone buys (dispatch-prompts.md § Rigour) — recommended from
#                                            # the brief's signals and picked by the user, so it may be set later; unset draws a WARN on every gated dispatch
#   program.sh milestone set --id <id> --status <queued|briefed|building|accepting|parked> [--reason "<r>"]
#   program.sh milestone set --id <id> --size <S|M|L|XL> | --rigour <profile>  --reason "<why>"   # re-sized / re-rigoured with a reason, kept in history
#   program.sh evidence add --id <id> --kind <kind> --note "<n>" [--file <path>]   # --file required for file kinds; the row stores the milestone branch's sha
#                                            # every kind of either profile may be recorded on any milestone; the profile decides only what accept DEMANDS
#   program.sh evidence clear --id <id>
#   program.sh accept --id <id>              # exit 0 → status done + "sized X · actual …" line + "Process cost since …" line; exit 2 → the first failing gate, listed
#                                            # gates in order: a gated dispatch exists · kind groups pinned by existing paths · the profile's evidence kinds,
#                                            # files present, each newer than the last gated worker dispatch and recorded at the branch's current tip
#                                            # (a branch that does not resolve here is a WARN) · hands-off has an ASSUMED row
#   program.sh decision add --text "<what>" --rationale "<why>" [--options "<a | b>"]
#                                            # after the user answered; a choice they handed over: --rationale "delegated: <their words>"
#   program.sh decision add --assumed --text "<what>" --alternative "<other reading>" --rationale "<why>" [--evidence measured|inferred|guess]
#                                            # a hands-off program only: any other asks the user (exit 2)
#                                            # an ASSUMED row's rationale opens with its evidence tier; unset, it is "guess"
#   program.sh dispatch check <prompt-file> [--kind worker|reader|reviewer|followup|brief] [--milestone <id>] [--over-cap "<why>"]
#                                            # exit 0 records the file (checksum, kind, time) in its dispatch/.gated — accept counts only those
#                                            # --milestone (or a file under milestones/<id>/dispatch/): WARN for each of the kind's skill groups no
#                                            # gated dispatch has pinned yet; WARN when the milestone has no rigour profile
#                                            # worker (default): every preamble clause line verbatim (whitespace-folded), TOUCH ONLY, VERIFY, an existing
#                                            # skill path; WARN on a dense card (with or without --milestone)
#                                            # reader/reviewer: RETURN shape, says it writes no file, an existing skill path — NO preamble: it is worker
#                                            # discipline (implement → verify → full suite) and contradicts a seat that writes nothing
#                                            # followup: says the preamble still binds, scope lock, VERIFY, RETURN, names the dispatch file it continues;
#                                            # recorded in .gated like a worker — accept's stale-evidence line is the newest worker OR follow-up
#                                            # brief: milestones/<id>/brief.md only — a literal `Verify: range` line, ## Acceptance, ## Scope, an existing skill
#                                            # path (WARN: no `Milestone: <id>` line naming this milestone); recorded in .gated, so on the taskmaster route its
#                                            # pins count at accept and no reviewer is sent to carry one
#                                            # fix cap: a milestone's 4th fix dispatch is refused — ask the user (hands-off: park it). A fix is any follow-up, a worker file named
#                                            # *fix*, and any other worker gated once the milestone has an evidence row, an accepting status or a gated
#                                            # reviewer (re-checking an unchanged file gated before that is not one);
#                                            # --over-cap "<why>" passes it and writes the reason to decisions.md (the user asked for another cycle)
#                                            # every kind but followup and brief: a MODEL: line the program's tier allows — a worker never inherits, even under
#                                            # --model auto (simulation 3 ran two thirds of its subagent turns on the session model unasked)
#                                            # --milestone + worker: WARN when the milestone is sized M or larger and no taskmaster index newer than
#                                            # the milestone's registration names it: a `Milestone: <id>` marker above its first table (ccm-work's index
#                                            # grammar), else, with no such marker, the id in its path or first five lines — an M+ milestone is briefed to
#                                            # taskmaster, a direct worker needs the user's yes in decisions.md
#                                            # --milestone + worker + index: WARN when the index's boost marker disagrees with the rigour profile — Ultra:/Goal:
#                                            # without boost=off on lean/standard (hands-off: brief goal-lean); adversarial with none or with Goal: (boost=off) —
#                                            # or a surface kind (auth api data-model form) is lean
#                                            # every kind: a state file named without an absolute path is a WARN
#   program.sh close [--divergent-ok "<why>"] # every milestone done/parked → archive the program (evidence paths rewritten); init may follow
#                                            # refuses when two done milestones' branches contain neither the other and no done milestone
#                                            # has kind integration — the product was never seen in one tree — unless --divergent-ok quotes the user saying they merge later
#   program.sh log                           # timeline from the record: status changes, dispatches, evidence, decisions — generated, not typed
#   program.sh suggestion add --text "<t>" [--from <id>]   # deferred-suggestion ledger (suggestions.md), printed at close
# Exit codes: 0 ok · 2 gate refused / bad vocabulary · 3 no program or bad usage · 4 jq missing · 5 state write failed
# Env: OVERSEER_ROOT overrides the project root (default: git toplevel, else $PWD).
#      OVERSEER_PREAMBLE overrides where `dispatch check` finds the canonical discipline preamble.
set -u

# Evidence profiles (kinds.tsv column 4): `ui`, a screen proven in a browser; `headless`, the two kinds a script can check for a kind with no screen — the suite ran, the command ran and was captured.
REQUIRED_UI="tests browser-happy browser-error viewport:mobile viewport:tablet viewport:desktop console-clean keyboard motion"
REQUIRED_HEADLESS="tests run-log"
OPTIONAL_KINDS="a11y review perf dark-mode progress"
PROFILES="ui headless"
FILE_KINDS="tests run-log browser-happy browser-error viewport:mobile viewport:tablet viewport:desktop console-clean keyboard motion"
# Every profile's kinds are recordable on any milestone; the profile decides only what accept demands.
KINDS_VOCABULARY=$(printf '%s\n' $REQUIRED_UI $REQUIRED_HEADLESS $OPTIONAL_KINDS | awk '!seen[$0]++' | tr '\n' ' ')
STATUSES="queued briefed building accepting done parked"
SIZES="S M L XL"
RIGOURS="lean standard adversarial"          # dispatch-prompts.md § Rigour: what scrutiny a milestone buys, decided from the brief, not the size
SURFACE_KINDS="auth api data-model form"     # kinds whose defects are irreversible or leak data: never lean
TIERS="opus auto"
MODELS_OPUS="opus sonnet haiku"            # tier opus: nothing above opus, in any seat
MODELS_AUTO="opus sonnet haiku inherit"    # tier auto: a seat may inherit the session model — only when the user asked at start

command -v jq >/dev/null 2>&1 || { echo "program.sh: jq is required" >&2; exit 4; }

root="${OVERSEER_ROOT:-}"
if [ -z "$root" ]; then
  root=$(git rev-parse --show-toplevel 2>/dev/null) || root="$PWD"
fi
dir="$root/.cc-artifacts/overseer"
# Programs opened before 2026-11-14 live in .claude/overseer/: the first call copies them here once and never touches the original.
if [ ! -e "$dir" ] && [ -d "$root/.claude/overseer" ]; then
  mkdir -p "$root/.cc-artifacts" && mkdir "$dir" 2>/dev/null && { cp -Rp "$root/.claude/overseer/." "$dir/" \
    || { echo "program.sh: copying $root/.claude/overseer to $dir failed — remove $dir and re-run; the original is untouched" >&2; exit 5; }; }
fi
state="$dir/program.json"

usage() { sed -n '3,/^set -u$/p' "$0" | sed '$d' >&2; exit 3; }
need_state() {
  [ -s "$state" ] || { echo "program.sh: no program under $dir — run /ccm-work:start" >&2; exit 3; }
  jq -e 'type=="object" and (.milestones|type=="array")' "$state" >/dev/null 2>&1 \
    || { echo "program.sh: $state is not a valid program (malformed JSON or missing milestones[])" >&2; exit 5; }
}
now() { date -u +%Y-%m-%dT%H:%M:%SZ; }
in_list() { local x="$1"; shift; for w in "$@"; do [ "$w" = "$x" ] && return 0; done; return 1; }
# index_header <00-INDEX.md>: the lines above the index's first table, the only lines ccm-work's index grammar lets hold a marker.
index_header() { awk '/^\|/ { exit } { print }' "$1" 2>/dev/null; }
# newer <a> <b>: a is newer than b. bash before 5 reads -nt to the whole second, so find -L -newer (-L follows a link as -nt does)
# decides only when neither -nt direction holds. GNU and current BSD find keep the nanoseconds; -nt stays for a find that does not (busybox).
newer() { [ "$1" -nt "$2" ] || { ! [ "$2" -nt "$1" ] && [ -n "$(find -L "$1" -prune -newer "$2" 2>/dev/null)" ]; }; }
arg() { [ -n "${2:-}" ] || { echo "program.sh: $1 needs a value" >&2; exit 3; }; printf '%s' "$2"; }
# noclobber creates the lock with O_EXCL inside the shell; not mkdir(1) (uutils' exits 0 when it loses the race) nor flock (macOS lacks it).
lock() {
  local n=0
  until ( set -C; : > "$state.lock" ) 2>/dev/null; do
    n=$((n+1)); [ "$n" -lt 200 ] || { echo "program.sh: state locked by another writer for 10s — remove $state.lock if stale" >&2; exit 5; }
    sleep 0.05
  done
  trap 'rm -f "$state.lock"' EXIT
}
unlock() { rm -f "$state.lock"; trap - EXIT; }
# The seal: every write records the state's cksum in $state.sum; a state that no longer matches was edited outside this script.
# No .sum (a program from before 0.14.0) passes until the first write seals it.
seal() { cksum < "$state" > "$state.sum.$$" && mv "$state.sum.$$" "$state.sum"; }
sealed() { [ -f "$state.sum" ] || return 0; [ "$(cksum < "$state")" = "$(cat "$state.sum" 2>/dev/null)" ]; }
seal_refuse() { echo "program.sh: $state was changed outside program.sh since its last write (its checksum is in $state.sum) — undo the edit; if you made it on purpose, record it: program.sh reseal --reason \"<what was edited and why>\"" >&2; exit 2; }
seal_gate() { lock; if sealed; then unlock; else unlock; seal_refuse; fi; }
seal_warn() { sealed || echo "program.sh: WARN $state was changed outside program.sh — every write, accept, close and dispatch check refuses until it is undone or resealed (program.sh reseal --reason)" >&2; }
write() { # $1.. = jq args + filter; read-modify-write under the lock, atomic replace, failure is fatal
  lock
  sealed || { unlock; seal_refuse; }
  local tmp="$state.tmp.$$"
  if jq "$@" "$state" > "$tmp" 2>"$tmp.err" && jq -e 'type=="object"' "$tmp" >/dev/null 2>&1; then
    mv "$tmp" "$state"; rm -f "$tmp.err"
    seal || { echo "program.sh: state written but its checksum was not — the next call will refuse it; run program.sh reseal --reason \"seal write failed\"" >&2; unlock; exit 5; }
    unlock
  else
    echo "program.sh: state write failed — $(head -1 "$tmp.err" 2>/dev/null)" >&2; rm -f "$tmp" "$tmp.err"; unlock; exit 5
  fi
}
has_ms() { jq -e --arg id "$1" '.milestones[] | select(.id==$id)' "$state" >/dev/null 2>&1; }
KINDS_FILE="$(cd "$(dirname "$0")/.." && pwd)/kinds.tsv"
kind_required() { grep -v '^#' "$KINDS_FILE" | awk -F'\t' -v k="$1" '$1==k {print $2}'; }
kind_known() { [ -n "$(kind_required "$1")" ]; }
# kind_profile <kind>: column 4, absent reads `ui`; milestone add refuses any other word, so a typo cannot demand a browser walk of a headless milestone.
kind_profile() { local p; p=$(grep -v '^#' "$KINDS_FILE" | awk -F'\t' -v k="$1" '$1==k {gsub(/[[:space:]]/,"",$4); print $4}'); printf '%s' "${p:-ui}"; }
required_kinds() { if [ "$(kind_profile "$1")" = headless ]; then printf '%s' "$REQUIRED_HEADLESS"; else printf '%s' "$REQUIRED_UI"; fi; }
# session_root_check: refuses when this session's transcript dir is another project's (its pipeline commands are unreachable); fails open when the session or transcript is unknown.
session_root_check() {
  local sid="${CLAUDE_CODE_SESSION_ID:-}" t enc want
  [ -n "$sid" ] || return 0
  t=$(ls -d "$HOME"/.claude/projects/*/"$sid".jsonl 2>/dev/null | head -1); [ -n "$t" ] || return 0
  enc=$(basename "$(dirname "$t")"); want=$(printf '%s' "$root" | sed 's#[^A-Za-z0-9]#-#g')
  case "$enc" in "$want" | "$want"-*) return 0 ;; esac   # a folder inside the project counts; so does a sibling <root>-x, encoded alike
  echo "program.sh: this Claude session was opened in another directory (transcript dir $enc), not in $root — the pipeline commands (ccm-work, ccm-design) are unreachable from here; start the session in $root, or, when the user picks to go on here, pass --foreign-session \"<their words>\" to init (recorded, every dispatch then WARNs)" >&2
  return 2
}
# pinned_groups_status <kind> <files...>: one "ok|missing|uninstalled <group>" line per group; a pin counts only when its path EXISTS.
# pins_in <files...>: every existing …/SKILL.md or …/references/<skill>/guide.md path in the files; a second, lenient pass allows spaces inside a path.
pins_in() {
  local f p
  for f in "$@"; do
    [ -f "$f" ] || continue
    { grep -oE '/[^ `"'"'"'<>)]*/skills/[a-z0-9-]+/references/[a-z0-9-]+/guide\.md' "$f"; grep -oE '/[^`"'"'"'<>):]*/skills/[a-z0-9-]+/references/[a-z0-9-]+/guide\.md' "$f"; grep -oE '/[^ `"'"'"'<>)]*/SKILL\.md' "$f"; grep -oE '/[^`"'"'"'<>):]*/SKILL\.md' "$f"; } 2>/dev/null | sort -u \
      | while IFS= read -r p; do [ -n "$p" ] && [ -f "$p" ] && printf '%s\n' "$p"; done
  done | sort -u
}
# plugin_installed <plugin> [skill]: the skill's file is in the plugin cache AND, when the start-time
# scan (capabilities.tsv) read this project's installs, the plugin is one of them — the cache is
# machine-wide, so a plugin installed for another project must not make a milestone owe it.
plugin_installed() {
  local avail sk="${2:-*}"
  # $sk unquoted: the default `*` must glob; a named skill is path-safe (kinds.tsv tokens)
  ls -d "$HOME"/.claude/plugins/cache/*/"$1"/*/skills/$sk/SKILL.md "$HOME"/.claude/plugins/cache/*/"$1"/*/skills/*/references/$sk/guide.md 2>/dev/null | grep -q . || return 1
  [ -f "$dir/capabilities.tsv" ] || return 0
  avail=$(grep -v '^#' "$dir/capabilities.tsv" | awk -F'\t' 'NR>1 && $2!="-" {print $2}' | tr ',' '\n' | sed '/^$/d' | sort -u)
  { [ -z "$avail" ] || printf '%s\n' "$avail" | grep -qx unknown || ! printf '%s\n' "$avail" | grep -q "^ccm-"; } && return 0
  printf '%s\n' "$avail" | grep -qx "$1"
}
pinned_groups_status() {
  local kind="$1"; shift; local g alt plugin skill hit inst pins
  pins=$(pins_in "$@")
  for g in $(kind_required "$kind"); do
    hit=0; inst=0
    for alt in $(printf '%s' "$g" | tr '|' ' '); do
      if [ "$alt" = stack ]; then
        printf '%s\n' "$pins" | grep -qE '/\.claude/skills/[A-Za-z0-9_-]+/SKILL\.md$|/(ccm-code|laravel|web-dev)/([^/ .][^/ ]*/)?skills/(laravel|inertia|nextjs|react-native|vite)-best-practices/SKILL\.md$' && hit=1
        # laravel/web-dev stand in only for a project on that stack: a Unity tree owes neither, wherever they are installed
        { ls "$root"/.claude/skills/*/SKILL.md >/dev/null 2>&1 ||
          { grep -qs '"laravel/framework"' "$root/composer.json" && plugin_installed ccm-code; } ||
          { grep -qsE '"(next|react|react-dom|react-native|expo|vite|@inertiajs/[a-z0-9]+)"[[:space:]]*:' "$root/package.json" "$root"/*/package.json "$root"/apps/*/package.json "$root"/packages/*/package.json &&
            plugin_installed ccm-code; }; } && inst=1
        continue
      fi
      plugin="${alt%%:*}"; skill="${alt#*:}"
      if [ "$plugin" = project ]; then
        printf '%s\n' "$pins" | grep -qE "/\.claude/skills/$skill/SKILL\.md$" && hit=1; [ -f "$root/.claude/skills/$skill/SKILL.md" ] && inst=1
      else
        printf '%s\n' "$pins" | grep -qE "/(ccm-work|ccm-code|ccm-design|ccm-guard|ccm-updater|taskmaster|task-runner|overseer|approaches|code-architecture|git-workflow|debugging|testing|brain|hindsight|ultra-deep-research|code-review|security|resilience|api-design|database|devops|laravel|web-dev|stack-scan|ui-ux|ui-libraries|craft-layer|design-kit|secret-scanning|candor|ask-ledger|skill-router|session-hud|plugin-updater)/([^/ .][^/ ]*/)?skills/($skill/SKILL|$skill/references/[a-z0-9-]+/guide|[a-z0-9-]+/references/$skill/guide)\.md$" && hit=1
        plugin_installed "$plugin" "$skill" && inst=1
      fi
    done
    if [ "$hit" = 1 ]; then echo "ok $g"; elif [ "$inst" = 1 ]; then echo "missing $g"; else echo "uninstalled $g"; fi
  done
}
# gated_files <id> [kind-filter]: dispatch files whose checksum still matches the one `dispatch check` recorded; an edited or unchecked file is not gated.
gated_files() {
  local id="$1" filt="${2:-}" gd sum k b f
  gd="$dir/milestones/$id/dispatch"; [ -f "$gd/.gated" ] || return 0
  while read -r sum k b; do
    b=${b% [0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z}
    [ -n "$b" ] && f="$gd/$b" && [ -f "$f" ] || continue
    [ -z "$filt" ] || in_list "$k" $filt || continue
    [ "$(cksum < "$f" | cut -d' ' -f1)" = "$sum" ] && printf '%s\n' "$f"
  done < <(awk '{last[$3]=$0} END{for (b in last) print last[b]}' "$gd/.gated")
}
# record_gated <file> <kind>: checksum, kind, basename, gating time into its milestone's .gated (the last row per file wins; rows written before 0.7.4 carry no time); a file outside milestones/<id>/dispatch/ is not recorded.
record_gated() { local fa; fa=$(abspath "$1"); [ -z "$(in_dispatch_dir "$fa")" ] || printf '%s %s %s %s\n' "$(cksum < "$1" | cut -d' ' -f1)" "$2" "$(basename "$1")" "$(now)" >> "$(dirname "$fa")/.gated"; }
GATED_AT='^[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z$'
abspath() { local d; d=$(cd "$(dirname "$1")" 2>/dev/null && pwd -P) || return 1; printf '%s/%s' "$d" "$(basename "$1")"; }
# in_dispatch_dir <abs-file>: prints the milestone id when the file lives under milestones/<id>/dispatch/ (logical or physical $dir)
in_dispatch_dir() { local f="$1" dp; dp=$(cd "$dir" 2>/dev/null && pwd -P) || dp="$dir"
  case "$f" in "$dir"/milestones/m[0-9]*/dispatch/*.md|"$dp"/milestones/m[0-9]*/dispatch/*.md) basename "$(dirname "$(dirname "$f")")";; esac; }
# in_brief_path <abs-file>: prints the milestone id when the file is milestones/<id>/brief.md (logical or physical $dir)
in_brief_path() { local f="$1" dp; dp=$(cd "$dir" 2>/dev/null && pwd -P) || dp="$dir"
  case "$f" in "$dir"/milestones/m[0-9]*/brief.md|"$dp"/milestones/m[0-9]*/brief.md) basename "$(dirname "$f")";; esac; }
FIX_CAP=3
# fix_since <id>: when the milestone started buying fixes — the earliest of its first evidence row, its first accepting status and its first gated reviewer; empty before any.
fix_since() { local a b g="$dir/milestones/$1/dispatch/.gated"
  a=$(jq -r --arg id "$1" '[.milestones[] | select(.id==$id) | ((.evidence // [])[].at), ((.history // [])[] | select(.status=="accepting") | .at)] | map(strings) | min // ""' "$state" 2>/dev/null)
  b=$( [ -f "$g" ] && awk -v t="$GATED_AT" '$2 == "reviewer" && NF >= 4 && $NF ~ t {print $NF}' "$g" | sort | head -n 1)
  printf '%s\n%s\n' "$a" "$b" | sed '/^$/d' | sort | head -n 1; }
# gated_before <id> <basename> <cksum> <since>: this file, unchanged, was gated as a worker by <since> (or by a row with no time). Stamps are whole seconds: a tie is "before".
gated_before() { local g="$dir/milestones/$1/dispatch/.gated"; [ -f "$g" ] || return 1
  awk -v b="$2" -v s="$3" -v since="$4" -v t="$GATED_AT" '$1 == s && $2 == "worker" && $3 == b { tm = (NF >= 4 && $NF ~ t) ? $NF : ""; if (tm == "" || tm <= since) f = 1 } END { exit !f }' "$g"; }
# fix_cycles <id> [skip-basename]: files .gated ever recorded as a fix cycle — every follow-up, a worker file named *fix*, and any worker gated after fix_since that was not gated unchanged by then. Misses: cycles inside a taskmaster run (task-runner counts those); a review-step fix sent before any reviewer was gated.
fix_cycles() { local g="$dir/milestones/$1/dispatch/.gated" s; [ -f "$g" ] || return 0; s=$(fix_since "$1")
  awk -v skip="${2:-}" -v since="$s" -v t="$GATED_AT" '
    $3 == skip { next }
    { tm = (NF >= 4 && $NF ~ t) ? $NF : "" }
    $2 == "worker" && (since == "" || tm == "" || tm <= since) { pre[$3 " " $1] = 1 }
    $2 == "followup" || ($2 == "worker" && ($3 ~ /fix/ || (since != "" && tm != "" && tm > since && !(($3 " " $1) in pre)))) { if (!seen[$3]++) print $3 }' "$g"; }
# Shared block templates/blocks/process-cost.md — edit there, re-paste byte-for-byte.
# Why, limits, history: rationale/derivations/templates-and-blocks.md § templates/blocks/process-cost.md
# cc_process_cost <since>: one line, what this session's process cost from <since> (epoch seconds, or ISO-8601 with Z or an offset) to
# now, read from CLAUDE_CODE_SESSION_ID's transcript (~/.claude/projects/*/<id>.jsonl) and its agent transcripts (subagents/agent-*.jsonl,
# subagents/workflows/*/agent-*.jsonl): tokens (input, output, cache writes, cache reads) of every record timestamped at or after <since>,
# once per message.id across all files; agents = agent transcripts holding a counted record; whole minutes since <since>. No prices.
# Otherwise `Process cost: unknown — <reason>` (no jq, no session id, no transcript, a bad <since>, jq failed). Status 0 always.
# Misses: other sessions' transcripts, records with no timestamp, compaction (it writes no usage record), agents writing elsewhere.
cc_process_cost() {
  local since="${1:-}" sid="${CLAUDE_CODE_SESSION_ID:-}" t="" f out
  command -v jq >/dev/null 2>&1 || { echo "Process cost: unknown — jq not found"; return 0; }
  case "$sid" in '' | *[!A-Za-z0-9_-]*) echo "Process cost: unknown — no session id (CLAUDE_CODE_SESSION_ID)"; return 0 ;; esac
  for f in "${CLAUDE_CONFIG_DIR:-${HOME:-}/.claude}"/projects/*/"$sid".jsonl; do [ -f "$f" ] && { t=$f; break; }; done
  [ -n "$t" ] || { echo "Process cost: unknown — no transcript for session $sid"; return 0; }
  out=$(set -- "$t"
    for f in "${t%.jsonl}"/subagents/agent-*.jsonl "${t%.jsonl}"/subagents/workflows/*/agent-*.jsonl; do [ -f "$f" ] && set -- "$@" "$f"; done
    jq -nrR --arg since "$since" --arg main "$t" '
      def off: if . == "Z" then 0 else ((.[1:3] | tonumber) * 3600 + ((.[3:] | ltrimstr(":")) as $m
        | if $m == "" then 0 else ($m | tonumber) * 60 end)) * (if .[0:1] == "-" then -1 else 1 end) end;
      def ep: if test("^[0-9]+$") then tonumber else
        capture("^(?<d>[0-9]{4}-[0-9]{2}-[0-9]{2})[T ](?<h>[0-9]{2}:[0-9]{2})(?<s>:[0-9]{2})?(\\.[0-9]+)?(?<z>Z|[+-][0-9]{2}(:?[0-9]{2})?)$")
        | ("\(.d)T\(.h)\(.s // ":00")Z" | fromdateiso8601) - (.z | off) end;
      def when: [strings | try ep catch empty] | .[0];
      def count($r; $f): ($r.message | if type == "object" then . else {} end) as $m
        | ($m.usage | if type == "object" then . else null end) as $u | ($m.id | if type == "string" then . else null end) as $id
        | if $u == null or $m.model == "<synthetic>" or ($id != null and .seen[$id]) then . else
            (if $id != null then .seen[$id] = true else . end) | ($u.cache_read_input_tokens // 0) as $cr
            | (($u.input_tokens // 0) + ($u.output_tokens // 0) + ($u.cache_creation_input_tokens // 0) + $cr) as $n
            | .cr += $cr | if $f == $main then .main += $n else .sub += $n | .agents[$f] = true end end;
      def tok: if . >= 999500 then (. / 10000 | round) as $c | "\($c / 100 | floor).\($c % 100 | if . < 10 then "0\(.)" else "\(.)" end)M"
        elif . >= 1000 then "\(. / 1000 | round)k" else "\(.)" end;
      def clock: if strflocaltime("%Y-%m-%d") == (now | strflocaltime("%Y-%m-%d")) then strflocaltime("%H:%M")
        else strflocaltime("%Y-%m-%d %H:%M") end;
      ($since | when) as $s
      | if $s == null then "Process cost: unknown — since \($since | tojson) is neither epoch seconds nor ISO-8601 with a zone" else
          reduce (inputs | try fromjson catch null | objects) as $r ({seen: {}, agents: {}, main: 0, sub: 0, cr: 0};
            ($r.timestamp | when) as $t | if $t != null and $t >= $s then count($r; input_filename) else . end)
          | (.main + .sub) as $all | (.agents | length) as $n | (now - $s) as $el
          | "Process cost since \($s | clock): \($n) agent\(if $n == 1 then "" else "s" end) · \($all | tok) tokens (main \(.main | tok),"
            + " subagents \(.sub | tok); \(if $all > 0 then (.cr * 100 / $all | round) else 0 end)% cache reads)"
            + " · \(if $el > 0 then ($el / 60 | floor) else 0 end) min" end' "$@" 2>/dev/null) || out=""
  [ -n "$out" ] || out="Process cost: unknown — jq could not read the transcript"
  printf '%s\n' "$out"
  return 0
}
# relay_file: where hooks/relay.ts listens for this session's note; the file is there only while it does.
relay_file() { printf '%s/ccm-work/relay/%s' "${CLAUDE_CONFIG_DIR:-${HOME:-}/.claude}" "${CLAUDE_CODE_SESSION_ID:-none}"; }
# tokens_in <process cost line>: its token total as a number, nothing when the line has none.
tokens_in() { printf '%s' "$1" | grep -oE '[0-9]+(\.[0-9]+)?[kM]? tokens' | head -n 1 | awk '{ n = $1 + 0; if ($1 ~ /M$/) n *= 1000000; else if ($1 ~ /k$/) n *= 1000; printf "%d", n }'; }
# spent_before: the tokens recorded for the sessions that relayed before this one.
spent_before() { jq -r --arg s "${CLAUDE_CODE_SESSION_ID:-}" '[(.spent // {}) | to_entries[] | select(.key != $s) | .value] | add // 0' "$state"; }
NEXT_FILTER='. as $p | [.milestones[] | select(.status!="done" and .status!="parked") | select(all((.depends // [])[]; . as $d | any($p.milestones[]; .id==$d and .status=="done")))] | .[0]'

cmd="${1:-}"; shift || true
case "$cmd" in
  init)
    goal=""; slug=""; base=""; hands=false; why=""; foreign=""; model="opus"; budget=""
    while [ $# -gt 0 ]; do case "$1" in
      --goal) goal=$(arg "$1" "${2:-}") || exit 3; shift 2;; --slug) slug=$(arg "$1" "${2:-}") || exit 3; shift 2;;
      --model) model=$(arg "$1" "${2:-}") || exit 3; shift 2;;
      --base) base=$(arg "$1" "${2:-}") || exit 3; shift 2;; --reason) why=$(arg "$1" "${2:-}") || exit 3; shift 2;;
      --foreign-session) foreign=$(arg "$1" "${2:-}") || exit 3; shift 2;;
      --budget-tokens) budget=$(arg "$1" "${2:-}") || exit 3; shift 2;;
      --hands-off) hands=true; shift;; *) usage;; esac; done
    [ -n "$goal" ] && [ -n "$slug" ] || usage
    case "${budget:-x}" in x) budget=null ;; *[!0-9]* | 0) echo "program.sh: --budget-tokens must be a positive whole number of tokens" >&2; exit 2 ;; esac
    if [ -z "$foreign" ]; then session_root_check || exit 2; fi
    printf '%s' "$slug" | grep -Eq '^[a-z0-9][a-z0-9-]*$' || { echo "program.sh: slug must be [a-z0-9-]" >&2; exit 2; }
    in_list "$model" $TIERS || { echo "program.sh: --model must be one of: $TIERS (opus: no seat above opus; auto: judgment seats may inherit the session model)" >&2; exit 2; }
    if [ "$hands" = true ] && [ -z "$why" ]; then
      echo "program.sh: --hands-off needs --reason — quote the request in which the user typed --hands-off; a run with nobody there and no typed flag lists its questions and stops" >&2; exit 2
    fi
    if [ -s "$state" ] && jq -e '(.milestones|length)>0' "$state" >/dev/null 2>&1; then
      echo "program.sh: a program with milestones exists here — /ccm-work:resume to continue it, or 'program.sh close' once every milestone is done or parked" >&2; exit 2
    fi
    [ -n "$base" ] || base=$(git -C "$root" branch --show-current 2>/dev/null)
    [ -n "$base" ] || base=main
    mkdir -p "$dir/milestones" && printf '*\n' > "$dir/.gitignore"
    jq -n --arg goal "$goal" --arg slug "$slug" --arg base "$base" --argjson hands "$hands" --arg why "$why" --arg fs "$foreign" --arg model "$model" --arg at "$(now)" --argjson budget "$budget" \
      '{version:1,goal:$goal,slug:$slug,base_branch:$base,hands_off:$hands,hands_off_reason:$why,foreign_session_reason:$fs,model:$model,created_at:$at,budget_tokens:$budget,milestones:[]}' > "$state"
    seal || { echo "program.sh: $state written but its checksum was not" >&2; exit 5; }
    [ -n "$foreign" ] && echo "program.sh: WARN foreign session recorded (\"$foreign\") — ccm-work and ccm-design commands are unreachable; every phase they own runs on the fallback" >&2
    [ "$hands" = true ] && [ "$budget" = null ] && echo "program.sh: WARN hands-off with no token budget — only the $FIX_CAP-fix-dispatch cap per milestone bounds this run; set one: program.sh budget --tokens <n>" >&2
    [ -f "$dir/decisions.md" ] || printf '# Decisions\n\nWhat the user answered and, in a hands-off run, what was decided for them: a row marked ASSUMED answers a question the user was not asked, and its options column holds the reading that was NOT taken.\n\n| when | decision | options | rationale |\n| --- | --- | --- | --- |\n' > "$dir/decisions.md"
    echo "program initialised: $state (base: $base, model tier: $model)";;

  status)
    need_state; seal_warn
    if [ "${1:-}" = "--json" ]; then cat "$state"; exit 0; fi
    assumed=$(grep -c '^| [^|]* | ASSUMED: ' "$dir/decisions.md" 2>/dev/null || true)
    jq -r --arg assumed "${assumed:-0}" '"program: " + .goal + "  [" + .slug + "]  base: " + .base_branch + "  model: " + (.model // "opus") + (if .hands_off then "  hands-off (" + (.hands_off_reason // "no reason recorded") + ")" else "" end),
           "milestones: " + ([.milestones[]|select(.status=="done")]|length|tostring) + "/" + (.milestones|length|tostring) + " done  ·  assumed decisions: " + $assumed + (if .budget_tokens then "  ·  token budget: " + (.budget_tokens|tostring) + " (this session and those that relayed to it)" else "" end),
           "",
           "id\tstatus\tkind\tsize\trigour\tbranch\tdepends\tevidence\twall\ttitle",
           (.milestones[] | [.id, .status, (.kind // "feature"), (.size // "M"), (.rigour // "" | if .=="" then "-" else . end), .branch, ((.depends // [])|join(",")|if .=="" then "-" else . end),
             ((.evidence // [])|map(.kind)|unique|join(",")|if .=="" then "-" else . end),
             (((.history // []) | map(select(.status=="briefed" or .status=="building")) | .[0].at) as $s
              | ((.history // []) | map(select(.status=="done")) | .[0].at) as $e
              | if $s == null then "-" elif $e == null then "open since " + $s[11:16] + "Z"
                else ((($e|fromdate) - ($s|fromdate)) / 60 | floor | tostring) + " min" end),
             (.title + (if .reason != "" then "  (" + .reason + ")" else "" end))] | @tsv)' "$state"
    nxt=$(jq -r "$NEXT_FILTER | .id // empty" "$state")
    echo; echo "next: ${nxt:-none}"
    if [ -z "$nxt" ] && jq -e '(.milestones|length)==0' "$state" >/dev/null; then
      echo "no milestones registered — the roadmap step has not run; /ccm-work:start writes it"
    fi;;

  next)
    need_state; seal_warn
    jq -r "$NEXT_FILTER"' | if . == null then "none" else .id + "\t" + .status + "\t" + .branch + "\t" + .title end' "$state";;

  resume)
    [ $# -eq 0 ] || usage
    rel=".cc-artifacts/overseer"
    [ -e "$state" ] || { echo "No overseer program here (no $rel/program.json) — /ccm-work:start opens one"; exit 0; }
    in=(-n); jq -e 'type=="object" and (.milestones|type=="array") and all(.milestones[]; type=="object")' "$state" >/dev/null 2>&1 && in=("$state")
    sug=missing
    if [ ! -f "$dir/decisions.md" ]; then dec="none, $rel/decisions.md is missing"
    elif [ ! -r "$dir/decisions.md" ]; then dec="unknown, $rel/decisions.md is unreadable"
    else dec=$(grep -E '^\| [0-9]{4}-' "$dir/decisions.md" | tail -n 1 | sed 's/^| //; s/ |$//' | awk -F' \\| ' '{print $2}'); fi
    if [ -f "$dir/suggestions.md" ]; then
      if [ -r "$dir/suggestions.md" ]; then sug=$(grep -cE '^\| [0-9]{4}-' "$dir/suggestions.md"); else sug=unreadable; fi
    fi
    jq -r --arg rel "$rel" --arg dec "${dec:-none recorded yet}" --arg sug "$sug" '
      def clean: tostring | gsub("\\s+"; " ") | ltrimstr(" ") | rtrimstr(" ");
      def short($n): if length <= $n then . else (.[0:$n] | sub("\\s+\\S*$"; "") | sub("[\\s,;:.—-]+$"; "")) as $w
        | (if ($w | length) > 0 and ($w | length) < $n then $w else .[0:$n - 1] end) + "…" end;
      def fit($head; $text; $tail): $head + ($text | clean | short([100 - ($head | length) - ($tail | length), 12] | max)) + $tail;
      def plural($k; $word): "\($k) \($word)" + (if $k == 1 then "" else "s" end);
      def plain: {queued: "not started", briefed: "brief written, work not started", building: "being built",
        accepting: "being checked for acceptance"}[tostring] // "status \(tostring)";
      ($rel + "/program.json") as $pj
      | (if $sug == "missing" then "no suggestions file yet" elif $sug == "unreadable" then "suggestions.md unreadable"
         else plural($sug | tonumber; "suggestion") end) as $s
      | ($rel + "/" + (if ($sug | test("^[0-9]+$")) then "suggestions.md, program.json" else "program.json" end)) as $where
      | if type != "object" then
          "Program: unreadable, \($pj) is not valid JSON with a milestones list",
          "Now: unknown until \($pj) can be read",
          "Next: restore \($pj); program.sh status names the error",
          fit("Last decision: "; $dec; ""),
          "Open: \($s), parked milestones unknown — \($where)"
        else
          .milestones as $m
          | ([$m[] | select(.status == "parked")] | length) as $parked
          | ([$m[] | select(.status == "briefed" or .status == "building" or .status == "accepting")] | .[0]) as $active
          | ('"$NEXT_FILTER"') as $next
          | ($active // $next) as $cur
          | ([$m[] | select(.status != "done" and .status != "parked")] | .[0]) as $stuck
          | fit("Program: "; .goal // .slug // "no goal recorded"; " — \([$m[] | select(.status == "done")] | length)/\($m | length) milestones done"
              + (if $parked > 0 then " (\($parked) parked)" else "" end)),
            if $cur != null then fit("Now: \($cur.id) "; $cur.title // ""; " — \($cur.status | plain), branch \($cur.branch // "none")")
            elif ($m | length) == 0 then "Now: no milestones yet, the roadmap has not been written"
            elif $stuck == null then "Now: nothing open, every milestone is done or parked"
            else "Now: nothing can start, \($stuck.id) waits on " + ([($stuck.depends // [])[] | . as $d
              | ([$m[] | select(.id == $d)][0].status // "not in the roadmap") as $st | select($st != "done") | "\($d) (\($st))"] | join(", ")) end,
            if $cur != null then
              if $cur.status == "queued" then "Next: start \($cur.id) — write its brief"
              elif $cur.status == "briefed" or $cur.status == "building" then "Next: check the workers or dispatch the brief for \($cur.id)"
              elif $cur.status == "accepting" then "Next: run accept for \($cur.id) — program.sh accept --id \($cur.id)"
              else "Next: look at \($cur.id) with program.sh status" end
            elif ($m | length) == 0 then "Next: write the roadmap — /ccm-work:start"
            elif $stuck == null then "Next: close the program — program.sh close"
            else "Next: retry what \($stuck.id) waits on, or park \($stuck.id)" end,
            fit("Last decision: "; $dec; ""),
            "Open: \($s), \(plural($parked; "parked milestone")) — \($where)"
        end
      | clean | short(100)' "${in[@]}" 2>/dev/null || echo "program.sh: resume could not read $state"
    open=$(jq -r '[.milestones[]? | select(.status == "briefed" or .status == "building" or .status == "accepting") | .id][0] // empty' "$state" 2>/dev/null)
    bash "$(dirname "$0")/../../task-runner/scripts/old-names.sh" "$state" "$dir/milestones/${open:-none}/brief.md" | sed 's/^/program.sh: this program was written for the old plugins: /' >&2;;

  milestone)
    need_state
    sub="${1:-}"; shift || true
    id=""; title=""; branch=""; depends=""; st=""; reason=""; kind="feature"; size="M"; rigour=""; newsize=""; newrig=""
    case "$sub" in
      add)
        while [ $# -gt 0 ]; do case "$1" in
          --id) id=$(arg "$1" "${2:-}") || exit 3; shift 2;; --title) title=$(arg "$1" "${2:-}") || exit 3; shift 2;;
          --branch) branch=$(arg "$1" "${2:-}") || exit 3; shift 2;; --depends) depends=$(arg "$1" "${2:-}") || exit 3; shift 2;;
          --kind) kind=$(arg "$1" "${2:-}") || exit 3; shift 2;; --size) size=$(arg "$1" "${2:-}") || exit 3; shift 2;;
          --rigour) rigour=$(arg "$1" "${2:-}") || exit 3; shift 2;;
          *) usage;; esac; done;;
      set)
        while [ $# -gt 0 ]; do case "$1" in
          --id) id=$(arg "$1" "${2:-}") || exit 3; shift 2;; --status) st=$(arg "$1" "${2:-}") || exit 3; shift 2;;
          --reason) reason=$(arg "$1" "${2:-}") || exit 3; shift 2;;
          --size) newsize=$(arg "$1" "${2:-}") || exit 3; shift 2;; --rigour) newrig=$(arg "$1" "${2:-}") || exit 3; shift 2;;
          --title|--branch|--depends|--kind) echo "program.sh: $1 is set only by 'milestone add'" >&2; exit 3;;
          *) usage;; esac; done;;
      *) usage;;
    esac
    [ -n "$id" ] || usage
    printf '%s' "$id" | grep -Eq '^m[0-9]+$' || { echo "program.sh: milestone id must be m<N>" >&2; exit 2; }
    case "$sub" in
      add)
        [ -n "$title" ] && [ -n "$branch" ] || usage
        has_ms "$id" && { echo "program.sh: $id already exists" >&2; exit 2; }
        kind_known "$kind" || { echo "program.sh: unknown kind '$kind' — one of: $(grep -v '^#' "$KINDS_FILE" | cut -f1 | tr '\n' ' ')" >&2; exit 2; }
        in_list "$(kind_profile "$kind")" $PROFILES || { echo "program.sh: kind '$kind' declares evidence profile '$(kind_profile "$kind")' in $KINDS_FILE — one of: $PROFILES" >&2; exit 2; }
        in_list "$size" $SIZES || { echo "program.sh: --size must be one of: $SIZES" >&2; exit 2; }
        [ -z "$rigour" ] || in_list "$rigour" $RIGOURS || { echo "program.sh: --rigour must be one of: $RIGOURS (dispatch-prompts.md § Rigour)" >&2; exit 2; }
        deps=$(printf '%s' "$depends" | tr ',' '\n' | sed '/^$/d' | jq -R . | jq -s 'unique')
        for d in $(printf '%s' "$depends" | tr ',' ' '); do
          [ "$d" = "$id" ] && { echo "program.sh: $id cannot depend on itself" >&2; exit 2; }
          has_ms "$d" || { echo "program.sh: dependency $d does not exist" >&2; exit 2; }
        done
        write --arg id "$id" --arg t "$title" --arg b "$branch" --arg kind "$kind" --arg size "$size" --arg rig "$rigour" --argjson deps "$deps" --arg at "$(now)" \
          '.milestones += [{id:$id,title:$t,branch:$b,kind:$kind,size:$size,rigour:$rig,depends:$deps,status:"queued",reason:"",evidence:[],history:[{status:"queued",at:$at}]}]'
        mkdir -p "$dir/milestones/$id/evidence" "$dir/milestones/$id/dispatch"
        echo "added $id ($branch, $kind, $size, rigour: ${rigour:-unset — ask which to buy before the first dispatch})";;
      set)
        has_ms "$id" || { echo "program.sh: no milestone $id" >&2; exit 2; }
        if [ -n "$newsize" ] || [ -n "$newrig" ]; then
          [ -z "$st" ] || { echo "program.sh: --size/--rigour and --status are separate calls" >&2; exit 3; }
          [ -n "$reason" ] || { echo "program.sh: re-sizing or re-rigouring needs --reason (what the brief showed that the roadmap guess did not)" >&2; exit 2; }
          [ -z "$newsize" ] || in_list "$newsize" $SIZES || { echo "program.sh: --size must be one of: $SIZES" >&2; exit 2; }
          [ -z "$newrig" ] || in_list "$newrig" $RIGOURS || { echo "program.sh: --rigour must be one of: $RIGOURS" >&2; exit 2; }
          write --arg id "$id" --arg s "$newsize" --arg rg "$newrig" --arg r "$reason" --arg at "$(now)" \
            '(.milestones[]|select(.id==$id)) |= (if $s != "" then .size=$s else . end | if $rg != "" then .rigour=$rg else . end | .history += [{at:$at, size:(if $s != "" then $s else null end), rigour:(if $rg != "" then $rg else null end), reason:$r}])'
          echo "$id → ${newsize:+size $newsize }${newrig:+rigour $newrig }($reason)"; exit 0
        fi
        in_list "$st" $STATUSES || { echo "program.sh: status must be one of: $STATUSES" >&2; exit 2; }
        [ "$st" = "done" ] && { echo "program.sh: 'done' is set only by 'accept'" >&2; exit 2; }
        [ "$st" = "parked" ] && [ -z "$reason" ] && { echo "program.sh: parked needs --reason" >&2; exit 2; }
        write --arg id "$id" --arg st "$st" --arg r "$reason" --arg at "$(now)" '(.milestones[]|select(.id==$id)) |= (.status=$st | .reason=$r | .history += [{status:$st,at:$at}])'
        echo "$id → $st";;
    esac;;

  evidence)
    need_state
    sub="${1:-}"; shift || true
    id=""; kind=""; note=""; file=""
    while [ $# -gt 0 ]; do case "$1" in
      --id) id=$(arg "$1" "${2:-}") || exit 3; shift 2;; --kind) kind=$(arg "$1" "${2:-}") || exit 3; shift 2;;
      --note) note=$(arg "$1" "${2:-}") || exit 3; shift 2;; --file) file=$(arg "$1" "${2:-}") || exit 3; shift 2;;
      *) usage;; esac; done
    [ -n "$id" ] || usage
    has_ms "$id" || { echo "program.sh: no milestone $id" >&2; exit 2; }
    case "$sub" in
      add)
        in_list "$kind" $KINDS_VOCABULARY || { echo "program.sh: kind must be one of: $KINDS_VOCABULARY" >&2; exit 2; }
        [ -n "$note" ] || { echo "program.sh: --note is required (what was done, in one line)" >&2; exit 2; }
        if in_list "$kind" $FILE_KINDS && [ -z "$file" ]; then
          echo "program.sh: kind $kind needs --file (a screenshot, dump or saved output a human can open)" >&2; exit 2
        fi
        if [ -n "$file" ]; then
          [ -f "$file" ] || { echo "program.sh: --file $file is not a regular file" >&2; exit 2; }
          [ -s "$file" ] || { echo "program.sh: --file $file is empty" >&2; exit 2; }
          file=$(abspath "$file")
          # A file kind needs a hooks/track-read.sh row from this session at or after the file's last change; no session id, or no row for this session, warns and records (fail-open, said).
          sid="${CLAUDE_CODE_SESSION_ID:-}"; rl="$dir/.reads"
          if [ -z "$sid" ] && in_list "$kind" $FILE_KINDS; then
            echo "program.sh: WARN read gate inactive — no session id (CLAUDE_CODE_SESSION_ID is unset: a plain terminal?); this row is recorded unread" >&2
          elif in_list "$kind" $FILE_KINDS; then
            if [ -f "$rl" ] && awk -F'\t' -v s="$sid" '$2==s {f=1} END{exit !f}' "$rl"; then
              # date -r is the mtime on both BSD and GNU; GNU `stat -f %m` succeeds and prints the MOUNT POINT (CI caught it)
              fm=$(date -r "$file" +%s 2>/dev/null || echo 0)
              awk -F'\t' -v s="$sid" -v f="$file" -v m="$fm" '$2==s && $3==f && ($1+0)>=(m+0) {ok=1} END{exit !ok}' "$rl" || {
                echo "program.sh: --file $file was not Read in this session since its last change — open it and look at what it shows, then record it (the ledger is $rl: epoch, session, path)" >&2; exit 2; }
            else
              echo "program.sh: WARN read gate inactive — no Read tracked for session $sid (hooks/track-read.sh not loaded? /reload-plugins and restart); this row is recorded unread" >&2
            fi
          fi
        fi
        # The branch tip the walk saw: accept refuses a row whose sha is no longer the tip, on every route.
        mbranch=$(jq -r --arg id "$id" '.milestones[]|select(.id==$id)|.branch // ""' "$state")
        sha=""; [ -z "$mbranch" ] || sha=$(git -C "$root" rev-parse --verify -q "$mbranch^{commit}" 2>/dev/null) || sha=""
        write --arg id "$id" --arg k "$kind" --arg n "$note" --arg f "$file" --arg at "$(now)" --arg sha "$sha" \
          '(.milestones[]|select(.id==$id)).evidence += [{kind:$k,note:$n,file:$f,at:$at,sha:$sha}]'
        echo "$id evidence: $kind";;
      clear)
        write --arg id "$id" '(.milestones[]|select(.id==$id)).evidence = []'
        echo "$id evidence cleared";;
      *) usage;;
    esac;;

  accept)
    need_state; seal_gate
    id=""
    while [ $# -gt 0 ]; do case "$1" in --id) id=$(arg "$1" "${2:-}") || exit 3; shift 2;; *) usage;; esac; done
    [ -n "$id" ] || usage
    has_ms "$id" || { echo "program.sh: no milestone $id" >&2; exit 2; }
    st=$(jq -r --arg id "$id" '.milestones[]|select(.id==$id)|.status' "$state")
    in_list "$st" building accepting || { echo "program.sh: $id is '$st' — accept runs from building/accepting" >&2; exit 2; }
    mkind=$(jq -r --arg id "$id" '.milestones[]|select(.id==$id)|.kind // "feature"' "$state")
    # the evidence set is the KIND's, not one global list: a headless kind has no viewport to walk
    rkinds=$(required_kinds "$mkind")
    missing=""; gone=""
    for k in $rkinds; do
      jq -e --arg id "$id" --arg k "$k" '.milestones[]|select(.id==$id)|.evidence[]|select(.kind==$k)' "$state" >/dev/null 2>&1 || missing="$missing $k"
    done
    while IFS= read -r f; do
      [ -n "$f" ] && [ ! -s "$f" ] && gone="$gone $f"
    done < <(jq -r --arg id "$id" '.milestones[]|select(.id==$id)|.evidence[]|.file' "$state")
    if [ -n "$missing" ] || [ -n "$gone" ]; then
      [ -n "$missing" ] && echo "program.sh: $id NOT accepted — missing evidence (kind $mkind, evidence profile $(kind_profile "$mkind")):$missing" >&2
      [ -n "$gone" ] && echo "program.sh: $id NOT accepted — evidence files no longer exist:$gone" >&2
      echo "record each with: program.sh evidence add --id $id --kind <kind> --note \"<what was done>\" --file <path>" >&2
      exit 2
    fi
    # Only dispatches that passed `dispatch check` and are unchanged since count.
    dfiles=(); while IFS= read -r f; do [ -n "$f" ] && dfiles+=("$f"); done < <(gated_files "$id")
    if [ "${#dfiles[@]}" -eq 0 ]; then
      echo "program.sh: $id NOT accepted — no gated dispatch under milestones/$id/dispatch/ (a file counts once 'dispatch check' passed it and it is unchanged since; .gated is the record)" >&2
      echo "every worker, reviewer and follow-up prompt is a dispatch file passed through: program.sh dispatch check <file> --kind <k> --milestone $id" >&2
      echo "taskmaster route (no prompt of your own): gate the brief instead — program.sh dispatch check $dir/milestones/$id/brief.md --kind brief" >&2
      exit 2
    fi
    unpinned=""
    while IFS= read -r line; do case "$line" in missing*) unpinned="$unpinned ${line#missing }";; esac; done < <(pinned_groups_status "$mkind" "${dfiles[@]}")
    if [ -n "$unpinned" ]; then
      echo "program.sh: $id NOT accepted — kind $mkind requires a skill from each group below, and no gated dispatch under milestones/$id/dispatch/ pins one by a path that exists:" >&2
      for g in $unpinned; do echo "  $g" >&2; done
      echo "pin it in the brief's skills list and gate it again (dispatch check <brief> --kind brief), or in the next dispatch (skill-path.sh <plugin> <skill>): this is the routing table in kinds.tsv — never send a reviewer only to carry a pin" >&2
      exit 2
    fi
    # Every required row must be newer than the newest gated worker/follow-up file: a walk before the last fix cycle walked older code.
    lastw=""; while IFS= read -r f; do [ -n "$f" ] || continue
      m=$(date -u -r "$f" +%Y-%m-%dT%H:%M:%SZ 2>/dev/null) || continue; [ "$m" \> "$lastw" ] && lastw="$m"; done < <(gated_files "$id" "worker followup")
    stale=""
    if [ -n "$lastw" ]; then
      for k in $rkinds; do
        last=$(jq -r --arg id "$id" --arg k "$k" '[.milestones[]|select(.id==$id)|.evidence[]|select(.kind==$k)|.at]|max // ""' "$state")
        [ "$last" \< "$lastw" ] && stale="$stale $k"
      done
    fi
    if [ -n "$stale" ]; then
      echo "program.sh: $id NOT accepted — evidence recorded before the last gated worker/follow-up dispatch ($lastw):$stale" >&2
      echo "the code changed after that walk: re-run acceptance.md for those kinds and record them again (evidence add appends; the newest row counts)" >&2
      exit 2
    fi
    # Every route, the taskmaster one included (its only gated file is the brief, so the line above never fires there): the newest row of each required kind was recorded at the branch's current tip.
    mbranch=$(jq -r --arg id "$id" '.milestones[]|select(.id==$id)|.branch' "$state")
    tip=""; [ -z "$mbranch" ] || tip=$(git -C "$root" rev-parse --verify -q "$mbranch^{commit}" 2>/dev/null) || tip=""
    if [ -n "$tip" ]; then
      moved=""
      for k in $rkinds; do
        s=$(jq -r --arg id "$id" --arg k "$k" '[.milestones[]|select(.id==$id)|.evidence[]|select(.kind==$k)] | last | .sha // ""' "$state")
        [ "$s" = "$tip" ] || moved="$moved $k"
      done
      if [ -n "$moved" ]; then
        echo "program.sh: $id NOT accepted — evidence not recorded at $mbranch's current tip (${tip:0:12}):$moved" >&2
        echo "the branch moved after that walk (a fix commit, a rebase, a commit from the main thread), or the row predates 0.14.0 and stored no sha: re-run acceptance.md for those kinds and record them again" >&2
        exit 2
      fi
    else
      echo "program.sh: WARN $id: branch ${mbranch:-<none>} does not resolve here — the evidence is not tied to a commit" >&2
    fi
    nfiles=$(jq -r --arg id "$id" '[.milestones[]|select(.id==$id)|.evidence[]|select(.file!="")|.file]|unique|length' "$state")
    [ "${nfiles:-0}" -ge 2 ] || echo "program.sh: WARN $id: every evidence row points at the same file — every kind behind one artefact is a claim, not a record (acceptance.md: one screenshot per line, one run log per run)" >&2
    # A gated brief carries Verify: range, so its run's close reviewed the range: no reviewer of the ccm-work's own is owed.
    [ -n "$(gated_files "$id" "reviewer brief")" ] || echo "program.sh: WARN $id: no gated reviewer dispatch (--kind reviewer) and no gated brief — the review step ran nowhere the record can see; skipping it is the user's choice, recorded in decisions.md" >&2
    if jq -e '.hands_off' "$state" >/dev/null 2>&1 && ! grep -q '^| [^|]* | ASSUMED: ' "$dir/decisions.md" 2>/dev/null; then
      echo "program.sh: $id NOT accepted — hands-off program with no ASSUMED decision; record what the Clarify step would have asked:" >&2
      echo "  program.sh decision add --assumed --text \"<reading taken>\" --alternative \"<reading not taken>\" --rationale \"<why>\"" >&2
      exit 2
    fi
    write --arg id "$id" --arg at "$(now)" '(.milestones[]|select(.id==$id)) |= (.status="done" | .reason="" | .accepted_at=$at | .history += [{status:"done",at:$at}])'
    echo "$id accepted → done"
    # The size was a roadmap guess: print what it took beside it; nothing scores the miss.
    msize=$(jq -r --arg id "$id" '.milestones[]|select(.id==$id)|.size // "M"' "$state")
    nw=$(gated_files "$id" "worker followup" | wc -l | tr -d ' '); ng=$(gated_files "$id" | wc -l | tr -d ' ')
    mbase=$(jq -r '.base_branch' "$state")
    lines=$(git -C "$root" diff --shortstat "$mbase...$mbranch" 2>/dev/null | sed -E 's/^ *[0-9]+ files? changed,? *//; s/ insertions?\(\+\)/+/; s/ deletions?\(-\)/-/; s/, */ /g' | tr -d '\n')
    began=$( { jq -r --arg id "$id" '.milestones[]|select(.id==$id)|.history[]|select(.status=="briefed" or .status=="building")|.at' "$state"
      awk -v t="$GATED_AT" 'NF >= 4 && $NF ~ t {print $NF}' "$dir/milestones/$id/dispatch/.gated" 2>/dev/null; } | sort | head -n 1)
    mins=$(jq -r --arg id "$id" --arg s "$began" '.milestones[]|select(.id==$id)|([.history[]|select(.status=="done")|.at]|max) as $e | if $s=="" or $e==null then "-" else ((($e|fromdate)-($s|fromdate))/60|floor|tostring) end' "$state")
    echo "sized $msize · actual: $ng gated dispatches ($nw worker/follow-up) · ${lines:-diff n/a} lines vs $mbase · $mins min"
    if [ -n "$began" ]; then cc_process_cost "$began"; else echo "Process cost: unknown — $id has no briefed, building or gated-dispatch time recorded"; fi
    # Name the next step here, at the decision point, not only in the skill text read hours earlier.
    nx=$(jq -r "$NEXT_FILTER"' | if . == null then "none" else .id + " (" + .title + ")" end' "$state")
    if [ "$nx" = none ]; then echo "next: none runnable — program.sh close (or park/unblock what remains)"
    elif [ -f "$(relay_file)" ]; then
      go="program.sh relay --id ${nx%% *} as the last call, then end the turn"
      if jq -e '.hands_off' "$state" >/dev/null 2>&1; then echo "next: $nx — hands-off: finish the branch step, write what the next session needs into the program's files, then $go: it starts by itself in a clean conversation"
      else echo "next: $nx — ask once: in a clean conversation ($go), here, or later with /ccm-work:resume"; fi
    elif jq -e '.hands_off' "$state" >/dev/null 2>&1; then echo "next: $nx — hands-off: deliver it in this session; stopping here is a decisions.md row"
    else echo "next: $nx — ask once: continue now, or /ccm-work:resume in a fresh session"; fi;;

  decision)
    need_state
    [ "${1:-}" = "add" ] || usage; shift
    text=""; why=""; opts="-"; assumed=false; alt=""; tier=""
    while [ $# -gt 0 ]; do case "$1" in
      --text) text=$(arg "$1" "${2:-}") || exit 3; shift 2;; --rationale) why=$(arg "$1" "${2:-}") || exit 3; shift 2;;
      --options) opts=$(arg "$1" "${2:-}") || exit 3; shift 2;; --alternative) alt=$(arg "$1" "${2:-}") || exit 3; shift 2;;
      --assumed) assumed=true; shift;; --evidence) tier=$(arg "$1" "${2:-}") || exit 3; shift 2;; *) usage;; esac; done
    [ -n "$text" ] && [ -n "$why" ] || usage
    if [ "$assumed" = true ]; then
      jq -e '.hands_off == true' "$state" >/dev/null 2>&1 || { echo "program.sh: --assumed is for a hands-off program, and this one is not — ask the user, then record the answer: decision add --text \"<what>\" --options \"<a | b>\" --rationale \"user: <answer>\" (a choice they handed over: \"delegated: <their words>\")" >&2; exit 2; }
      [ -n "$alt" ] || { echo "program.sh: --assumed needs --alternative (the reading you did NOT take)" >&2; exit 2; }
      text="ASSUMED: $text"; opts="not taken: $alt"
      tier=${tier:-guess}
    fi
    case "$tier" in
      ''|measured|inferred|guess) ;;
      *) echo "program.sh: --evidence takes measured, inferred or guess" >&2; exit 2 ;;
    esac
    [ -z "$tier" ] || why="$tier: $why"
    printf '| %s | %s | %s | %s |\n' "$(now)" "$text" "$opts" "$why" >> "$dir/decisions.md"
    echo "decision recorded";;

  suggestion)
    need_state
    [ "${1:-}" = "add" ] || usage; shift
    text=""; from="-"
    while [ $# -gt 0 ]; do case "$1" in --text) text=$(arg "$1" "${2:-}") || exit 3; shift 2;; --from) from=$(arg "$1" "${2:-}") || exit 3; shift 2;; *) usage;; esac; done
    [ -n "$text" ] || usage
    [ -f "$dir/suggestions.md" ] || printf '# Deferred suggestions\n\nWhat the program saw and did not build; the user picks. One row per item, newest last.\n\n| when | from | suggestion |\n| --- | --- | --- |\n' > "$dir/suggestions.md"
    printf '| %s | %s | %s |\n' "$(now)" "$from" "$text" >> "$dir/suggestions.md"
    echo "suggestion recorded";;

  log)
    need_state
    { jq -r '.milestones[] | .id as $id | ((.history // [])[] | [.at, $id, (if .status then "status → " + .status else "re-scored" + (if .size then " size " + .size else "" end) + (if .rigour then " rigour " + .rigour else "" end) end)] | @tsv), ((.evidence // [])[] | [.at, $id, "evidence " + .kind + (if .file != "" then " (" + (.file|split("/")|last) + ")" else "" end)] | @tsv)' "$state"
      for f in "$dir"/milestones/*/dispatch/*.md; do [ -f "$f" ] || continue
        m=$(basename "$(dirname "$(dirname "$f")")"); printf '%s\t%s\tdispatch %s\n' "$(date -u -r "$f" +%Y-%m-%dT%H:%M:%SZ)" "$m" "$(basename "$f")"; done
      grep -E '^\| [0-9]{4}-' "$dir/decisions.md" 2>/dev/null | sed 's/^| //; s/ |$//' | awk -F' \\| ' '{printf "%s\t-\tdecision %s\n", $1, $2}'
      grep -E '^\| [0-9]{4}-' "$dir/suggestions.md" 2>/dev/null | sed 's/^| //; s/ |$//' | awk -F' \\| ' '{printf "%s\t%s\tsuggestion %s\n", $1, $2, $3}'
    } | sort | awk -F'\t' 'BEGIN{print "at\tmilestone\tevent"} {print}';;

  reseal)
    need_state
    why=""
    while [ $# -gt 0 ]; do case "$1" in --reason) why=$(arg "$1" "${2:-}") || exit 3; shift 2;; *) usage;; esac; done
    [ -n "$why" ] || usage
    lock
    if [ -f "$state.sum" ] && sealed; then unlock; echo "program.sh: $state matches its checksum — nothing to reseal"; exit 0; fi
    row=""; [ -f "$state.sum" ] && row=1
    seal || { unlock; echo "program.sh: resealing $state failed" >&2; exit 5; }
    unlock
    if [ -n "$row" ]; then printf '| %s | %s | %s | %s |\n' "$(now)" "program.json edited outside program.sh, resealed" "-" "$why" >> "$dir/decisions.md"; echo "state resealed: $state.sum (decisions.md records why)"
    else echo "state sealed: $state.sum (it had no checksum yet)"; fi;;

  hands-off)
    need_state
    on=""; why=""
    while [ $# -gt 0 ]; do case "$1" in on) on=true; shift;; off) on=false; shift;; --reason) why=$(arg "$1" "${2:-}") || exit 3; shift 2;; *) usage;; esac; done
    [ -n "$on" ] && [ -n "$why" ] || usage
    write --argjson b "$on" --arg r "$why" '.hands_off = $b | .hands_off_reason = (if $b then $r else "" end)'
    [ "$on" = true ] && say="hands-off switched on" || say="hands-off switched off"
    printf '| %s | %s | %s | %s |\n' "$(now)" "$say" "-" "$why" >> "$dir/decisions.md"
    echo "$say";;

  relay)
    # What an earlier call left is taken back first, so a refusal below leaves nothing that starts.
    note=$(relay_file); [ ! -f "$note" ] || : > "$note"
    need_state; seal_gate
    [ "${1:-}" = "--id" ] && [ -n "${2:-}" ] && [ $# -eq 2 ] || usage
    id=$2; has_ms "$id" || { echo "program.sh: no milestone $id" >&2; exit 2; }
    st=$(jq -r --arg id "$id" '.milestones[]|select(.id==$id)|.status' "$state")
    case "$st" in done | parked) echo "program.sh: $id is $st — relay to the one program.sh next names" >&2; exit 2 ;; esac
    open=$(jq -r --arg id "$id" '. as $p | [.milestones[] | select(.id == $id) | (.depends // [])[] | . as $d | select(any($p.milestones[]; .id == $d and .status == "done") | not)] | join(", ")' "$state")
    [ -z "$open" ] || { echo "program.sh: $id waits on $open — relay to the one program.sh next names" >&2; exit 2; }
    cannot="program.sh: this session cannot start $id in a clean conversation (claude -p, the desktop app, an older Claude Code or CC_RELAY=off) — hands-off: deliver it here; else the user types /ccm-work:resume $id in a fresh session"
    [ -f "$note" ] || { echo "$cannot" >&2; exit 2; }
    cl=$(cc_process_cost "$(jq -r '.created_at' "$state")"); sp=$(tokens_in "$cl"); bud=$(jq -r '.budget_tokens // empty' "$state")
    if [ -n "$sp" ]; then
      write --arg s "$CLAUDE_CODE_SESSION_ID" --argjson n "$sp" '.spent[$s] = $n'
      sp=$((sp + $(spent_before)))
      [ -z "$bud" ] || [ "$sp" -lt "$bud" ] || { echo "program.sh: token budget $bud spent ($sp tokens) — start nothing else: report where the program stands, and that the user can raise it (program.sh budget --tokens <n>)" >&2; exit 2; }
    elif [ -n "$bud" ]; then echo "program.sh: WARN token budget $bud set, but this session's spend is unreadable: $cl" >&2; fi
    { jq -cn --arg next "$id" --arg program "$state" --argjson hands "$(jq '.hands_off // false' "$state")" '{next:$next,program:$program,hands_off:$hands,at:(now|floor)}' > "$note.$$" && mv "$note.$$" "$note"; } 2>/dev/null \
      || { rm -f "$note.$$" 2>/dev/null; echo "$cannot; its note could not be written: $note" >&2; exit 2; }
    echo "$id starts in a clean conversation when this turn ends. End it now: only the program's files go along.";;

  budget)
    need_state
    [ "${1:-}" = "--tokens" ] && [ -n "${2:-}" ] || usage
    case "$2" in off) b=null ;; *[!0-9]* | 0) echo "program.sh: --tokens must be a positive whole number or off" >&2; exit 2 ;; *) b=$2 ;; esac
    write --argjson b "$b" '.budget_tokens = $b'
    echo "token budget: $2";;

  dispatch)
    [ "${1:-}" = "check" ] && [ -n "${2:-}" ] || usage
    f="$2"; kind="worker"; ms=""; overcap=""; caprow=""; shift 2
    while [ $# -gt 0 ]; do case "$1" in --kind) kind=$(arg "$1" "${2:-}") || exit 3; shift 2;; --milestone) ms=$(arg "$1" "${2:-}") || exit 3; shift 2;;
      --over-cap) overcap=$(arg "$1" "${2:-}") || exit 3; shift 2;; *) usage;; esac; done
    in_list "$kind" worker reader reviewer followup brief || { echo "program.sh: --kind must be worker, reader, reviewer, followup or brief" >&2; exit 2; }
    [ -f "$f" ] || { echo "program.sh: no such prompt file $f" >&2; exit 3; }
    [ ! -s "$state" ] || seal_gate
    miss=""; warn=""
    # The budget is this session's spend since the program began (cc_process_cost reads one session's transcripts).
    bud=$( [ -s "$state" ] && jq -r '.budget_tokens // empty' "$state" 2>/dev/null )
    if [ -n "$bud" ]; then
      cl=$(cc_process_cost "$(jq -r '.created_at' "$state")")
      sp=$(tokens_in "$cl")
      was=$(spent_before)
      [ -z "$sp" ] || [ "$was" = 0 ] || { sp=$((sp + was)); cl="$cl; $was tokens in the sessions before it"; }
      if [ -z "$sp" ]; then warn="$warn
  token budget $bud set, but this session's spend is unreadable: $cl"
      elif [ "$sp" -ge "$bud" ]; then
        echo "program.sh: dispatch prompt $f NOT ready: token budget $bud spent ($cl). Stop dispatching: ask the user whether to raise it (program.sh budget --tokens <n>) or park the milestone, and say what it did not buy yet; hands-off: park it with that reason" >&2; exit 2
      fi
    fi
    # a file under milestones/<id>/dispatch/ names its milestone; --milestone overrides (and is required elsewhere for the kind WARNs)
    [ -n "$ms" ] || ms=$(in_dispatch_dir "$(abspath "$f")")
    if [ "$kind" = brief ]; then
      # The taskmaster run is built from the brief, so the brief is where that route's skill pins live; gating it lets accept count them.
      bms=$(in_brief_path "$(abspath "$f")")
      [ -n "$bms" ] && [ -s "$state" ] && has_ms "$bms" || { echo "program.sh: --kind brief gates a registered milestone's own brief ($dir/milestones/<id>/brief.md), not $f" >&2; exit 2; }
      grep -qE '^Verify: range[[:space:]]*$' "$f" || miss="$miss
  no literal 'Verify: range' line (without it task-runner reviews and controls every card)"
      grep -qE '^## Acceptance' "$f" || miss="$miss
  no ## Acceptance section"
      grep -qE '^## Scope' "$f" || miss="$miss
  no ## Scope section"
      [ -n "$(pins_in "$f")" ] || miss="$miss
  no skill pinned by an absolute path that exists (…/SKILL.md)"
      [ -n "$miss" ] && { echo "program.sh: brief $f NOT ready:$miss" >&2; exit 2; }
      grep -qE "^Milestone: $bms[[:space:]]*\$" "$f" || warn="$warn
  no literal 'Milestone: $bms' line — task-cards copies it into the card index, where dispatch check and resume find this milestone's run; without it they match $bms in the index path or its first five lines"
      mkind=$(jq -r --arg id "$bms" '.milestones[]|select(.id==$id)|.kind // "feature"' "$state")
      others=(); for o in "$dir/milestones/$bms/dispatch/"*.md; do [ -f "$o" ] && others+=("$o"); done
      while IFS= read -r line; do case "$line" in missing*) warn="$warn
  kind $mkind: neither the brief nor a gated dispatch for $bms pins ${line#missing } yet — accept will refuse until one does";; esac
      done < <(pinned_groups_status "$mkind" "$f" ${others[@]+"${others[@]}"})
      [ -n "$warn" ] && echo "program.sh: brief $f WARN:$warn" >&2
      mkdir -p "$dir/milestones/$bms/dispatch"
      printf '%s brief ../brief.md %s\n' "$(cksum < "$f" | cut -d' ' -f1)" "$(now)" >> "$dir/milestones/$bms/dispatch/.gated"
      echo "brief ok (its pins count at accept): $f"; exit 0
    fi
    # A milestone buys $FIX_CAP fix dispatches in total; the next one parks it, unless the user asked for more (--over-cap, recorded).
    # A worker is a fix by its name, or by when it is gated: once the milestone has evidence, an accepting status or a gated reviewer.
    isfix=""
    if [ -n "$ms" ]; then
      case "$kind" in
        followup) isfix=1 ;;
        worker) case "$(basename "$f")" in *fix*) isfix=1 ;;
          *) fs=$(fix_since "$ms"); { [ -z "$fs" ] || [ ! "$(now)" \> "$fs" ] || gated_before "$ms" "$(basename "$f")" "$(cksum < "$f" | cut -d' ' -f1)" "$fs"; } || isfix=1 ;; esac ;;
      esac
    fi
    if [ -n "$isfix" ]; then
      spent=$(fix_cycles "$ms" "$(basename "$f")" | tr '\n' ' ')
      if [ "$(printf '%s' "$spent" | wc -w | tr -d ' ')" -ge "$FIX_CAP" ]; then
        [ -n "$overcap" ] || { echo "program.sh: dispatch prompt $f NOT ready: $ms has spent its $FIX_CAP fix dispatches ( $spent). Ask the user: park it with the failing line (program.sh milestone set --id $ms --status parked --reason \"<line>\"), buy another fix (--over-cap \"<their words>\"), or change the acceptance line. Hands-off: park it and record the rest as suggestions" >&2; exit 2; }
        caprow="fix dispatch over the cap of $FIX_CAP on $ms: $(basename "$f")"
      fi
    fi
    pre="${OVERSEER_PREAMBLE:-$(dirname "$0")/../../../skills/delegation-contracts/references/discipline-preamble.md}"
    if [ "$kind" = followup ]; then
      # A follow-up reaches a live worker that holds the preamble: it must say it still binds, keep the scope lock, VERIFY, RETURN, and name the dispatch file it continues.
      grep -qiE 'preamble' "$f" || miss="$miss
  a follow-up must say the discipline preamble still applies (it is in the worker's context, not in this file)"
      grep -qE 'TOUCH ONLY|Touch only|touch only' "$f" || miss="$miss
  no TOUCH ONLY scope lock (say 'same TOUCH ONLY set' or list the additions)"
      grep -qE '(VERIFY|Verify)' "$f" || miss="$miss
  no VERIFY command"
      grep -qE 'RETURN' "$f" || miss="$miss
  no RETURN shape"
      grep -qE '/[A-Za-z0-9_./-]+/dispatch/[A-Za-z0-9_.-]+\.md' "$f" || miss="$miss
  does not name the dispatch file it continues (…/dispatch/<n>.md, absolute)"
      [ -n "$miss" ] && { echo "program.sh: dispatch prompt $f NOT ready:$miss" >&2; exit 2; }
      [ -z "$caprow" ] || printf '| %s | %s | %s | %s |\n' "$(now)" "$caprow" "-" "$overcap" >> "$dir/decisions.md"
      record_gated "$f" followup; echo "dispatch prompt ok (followup): $f"; exit 0
    fi
    # The preamble is worker discipline; a reader/reviewer carries none ("run the full check suite" contradicts "you write no file").
    if [ "$kind" != worker ]; then :
    elif [ -n "$pre" ] && [ -f "$pre" ]; then
      # Every line of every numbered clause, whitespace folded: a reflowed paragraph still counts as verbatim, a changed word does not.
      folded=$(tr '\n' ' ' < "$f" | tr -s '[:space:]' ' ')
      clause=""; n=0
      while IFS= read -r line; do
        if printf '%s' "$line" | grep -qE '^[0-9]+\. '; then clause="${line%%.*}"; fi
        [ -n "$clause" ] || continue
        l=$(printf '%s' "$line" | tr -s '[:space:]' ' ' | sed -E 's/^ //; s/ $//'); [ -n "$l" ] || continue
        printf '%s' "$folded" | grep -qF -- "$l" || { n=$((n+1)); [ "$n" -le 3 ] && miss="$miss
  preamble clause $clause missing or reworded: ${l:0:60}…"; }
      done < "$pre"
      [ "$n" -gt 3 ] && miss="$miss
  … and $((n-3)) more preamble lines — cat the canonical file in, never retype it"
    else
      n=$(grep -cE '^[0-9]+\. ' "$f" 2>/dev/null || true)
      [ "${n:-0}" -ge 9 ] || miss="$miss
  discipline preamble: fewer than 9 numbered clauses (canonical file not found; set OVERSEER_PREAMBLE)"
    fi
    if [ "$kind" = worker ]; then
      grep -qE 'TOUCH ONLY|Touch only|touch only' "$f" || miss="$miss
  no TOUCH ONLY scope lock"
      grep -qE '(VERIFY|Verify)' "$f" || miss="$miss
  no VERIFY command"
    else
      grep -qE 'RETURN' "$f" || miss="$miss
  no RETURN shape (a $kind dispatch is judged by what it returns)"
      grep -qE 'write no file|read-only|WRITE NO FILES|writes nothing' "$f" || miss="$miss
  a $kind dispatch must say it writes no file"
    fi
    # MODEL: the seat's model, bound by the program tier; a dispatch naming none inherits the session model silently.
    tier="opus"; [ -s "$state" ] && tier=$(jq -r '.model // "opus"' "$state" 2>/dev/null || echo opus)
    allowed="$MODELS_OPUS"; [ "$tier" = auto ] && [ "$kind" != worker ] && allowed="$MODELS_AUTO"   # a worker never inherits: judgment seats only
    # a sentence-ending period is prose, not part of the name: the templates read as sentences and `opus.` was refused twice (retro 2026-11-05)
    mval=$(grep -m1 -oE '^MODEL: *[a-z0-9.-]+' "$f" | sed -E 's/^MODEL: *//; s/\.+$//')
    if [ -z "$mval" ]; then miss="$miss
  no MODEL: line (tier $tier allows: $allowed) — the Agent call must pass the same value"
    elif ! in_list "$mval" $allowed; then miss="$miss
  MODEL: $mval is above the program tier '$tier' for a $kind seat (allows: $allowed) — only a reader/reviewer under --model auto may inherit the session model"
    fi
    [ -n "$(pins_in "$f")" ] || miss="$miss
  no skill pinned by an absolute path that exists (…/SKILL.md)"
    grep -qE '(^|[[:space:]`"'"'"'(=:])/[A-Za-z0-9_.-]+/[A-Za-z0-9_./-]+' "$f" || miss="$miss
  no absolute path anywhere"
    for sf in decisions.md findings.md brief.md direction.md; do
      if grep -q "$sf" "$f" && ! grep -qE "/[A-Za-z0-9_./-]+/$sf" "$f"; then warn="$warn
  $sf is mentioned without an absolute path — the delegate cannot find it"; fi
    done
    if grep -qiE 'npm run dev|vp dev|artisan serve' "$f" && ! grep -qiE '(^|[^a-z])(stop|kill)([^a-z]|$)|public/hot' "$f"; then warn="$warn
  the prompt may start a dev server and never says to stop it"; fi
    items=$(grep -cE '^[[:space:]]*[0-9]+\. ' "$f" || true); sections=$(grep -cE '^[[:space:]]*[A-H]\. ' "$f" || true)
    # the preamble itself is nine numbered clauses; a card is dense past twelve items of its own
    if [ "$kind" = worker ] && { [ "${items:-0}" -gt 21 ] || [ "${sections:-0}" -gt 3 ]; }; then warn="$warn
  dense card: $((items-9)) numbered items / $sections lettered sections — simulation 2's densest cards are where follow-ups bypassed the gate; split per reviewer section unless the file sets overlap"; fi
    if [ -n "$ms" ] && [ -s "$state" ]; then
      has_ms "$ms" || { echo "program.sh: no milestone $ms" >&2; exit 2; }
      mkind=$(jq -r --arg id "$ms" '.milestones[]|select(.id==$id)|.kind // "feature"' "$state")
      others=(); for o in "$dir/milestones/$ms/dispatch/"*.md "$dir/milestones/$ms/brief.md"; do [ -f "$o" ] && others+=("$o"); done
      while IFS= read -r line; do
        case "$line" in
          missing*) warn="$warn
  kind $mkind: no gated dispatch for $ms pins ${line#missing } yet — accept will refuse until one does";;
          uninstalled*) warn="$warn
  kind $mkind: ${line#uninstalled } is not installed — record the fallback (capability-map.md) in decisions.md";;
        esac
      done < <(pinned_groups_status "$mkind" "$f" ${others[@]+"${others[@]}"})
      if [ "$(jq -r '.foreign_session_reason // ""' "$state")" != "" ]; then warn="$warn
  foreign session: pipeline commands unreachable — this prompt is the fallback, say so in findings.md"; fi
      # Size routes the pipeline: S may go straight to a worker, M+ is briefed to taskmaster, proven by a card index newer than the milestone.
      msize=$(jq -r --arg id "$ms" '.milestones[]|select(.id==$id)|.size // "M"' "$state")
      mrig=$(jq -r --arg id "$ms" '.milestones[]|select(.id==$id)|.rigour // ""' "$state")
      hands=$(jq -r '.hands_off // false' "$state")
      [ -n "$mrig" ] || warn="$warn
  $ms has no rigour profile — score the brief's signals (dispatch-prompts.md § Rigour) and ask the user which to buy (hands-off: the scored one), then set it: program.sh milestone set --id $ms --rigour lean|standard|adversarial --reason \"<signals>\""
      if [ "$mrig" = lean ] && in_list "$mkind" $SURFACE_KINDS; then warn="$warn
  kind $mkind is never lean — its defects are irreversible or leak data; re-rigour to standard or adversarial"; fi
      if [ "$kind" = worker ]; then
        # The index must name this milestone and be newer than its registration, not its brief (amending a brief mid-milestone is normal); the newest wins.
        # An index names it by a `Milestone: <id>` marker above its first table (ccm-work's index grammar); one with no such marker, by the id in its path or first five lines.
        idx=""; idre="(^|[^a-z0-9])$ms([^a-z0-9]|$)"
        reg=$(jq -r --arg id "$ms" '.milestones[]|select(.id==$id)|.history[0].at // ""' "$state")
        # taskmaster before 2026-11-14 wrote its indexes under taskmaster-docs/tasks/: those still count.
        while IFS= read -r i; do
          [ ! "$(date -u -r "$i" +%Y-%m-%dT%H:%M:%SZ 2>/dev/null)" \< "$reg" ] || continue
          mid=$(index_header "$i" | sed -nE 's/^Milestone: ([A-Za-z0-9][A-Za-z0-9._-]*)[[:space:]]*$/\1/p' | head -n 1)
          if [ -n "$mid" ]; then [ "$mid" = "$ms" ] || continue
          else printf '%s\n' "$i" | grep -qE "$idre" || head -5 "$i" | grep -qE "$idre" || continue; fi
          if [ -z "$idx" ] || newer "$i" "$idx"; then idx="$i"; fi
        done < <(find "$root/.cc-artifacts/taskmaster/tasks" "$root/taskmaster-docs/tasks" -name 00-INDEX.md 2>/dev/null)
        [ "$msize" = S ] || [ -n "$idx" ] || warn="$warn
  size $msize: $ms is briefed to taskmaster (/ccm-work:task <brief>), and no card index under .cc-artifacts/taskmaster/tasks/ registered after $ms names it — a direct worker here needs the user's yes to skipping the pipeline, recorded in decisions.md"
        # Ultra:/Goal: is ccm-work's Extreme Boost (code red-team included); the rigour profile says whether it is worth buying. `Goal: true (boost=off)` is goal-lean.
        if [ -n "$idx" ]; then
          # Markers sit above the index's first table, exact from their first character (ccm-work's index grammar).
          if index_header "$idx" | grep -E '^(Goal|Ultra): true([[:space:]]|$)' | grep -qv 'boost=off'; then
            if in_list "$mrig" lean standard; then
              if [ "$hands" = true ]; then warn="$warn
  rigour $mrig, but the card index $idx is boosted — hands-off no longer needs the boost: brief /ccm-work:task goal-lean <brief>"
              else warn="$warn
  rigour $mrig, but the card index $idx carries an Ultra:/Goal: marker — the code red-team was bought where the profile says not to; brief /ccm-work:task <brief> without the token, or, when the user bought it, re-rigour with their answer as the reason"; fi
            fi
          elif [ "$mrig" = adversarial ]; then warn="$warn
  rigour adversarial, but the card index $idx carries no Ultra: marker (or a Goal: boost=off one) — brief /ccm-work:task ultra <brief> (interactive) or goal, never goal-lean (hands-off), or, when the user picked less scrutiny, re-rigour with their answer as the reason"
          fi
        fi
      fi
    fi
    [ -n "$warn" ] && echo "program.sh: dispatch prompt $f WARN:$warn" >&2
    if [ -n "$miss" ]; then echo "program.sh: dispatch prompt $f NOT ready:$miss" >&2; exit 2; fi
    [ -z "$caprow" ] || printf '| %s | %s | %s | %s |\n' "$(now)" "$caprow" "-" "$overcap" >> "$dir/decisions.md"
    record_gated "$f" "$kind"
    echo "dispatch prompt ok ($kind): $f";;

  close)
    need_state; seal_gate
    divok=""
    while [ $# -gt 0 ]; do case "$1" in --divergent-ok) divok=$(arg "$1" "${2:-}") || exit 3; shift 2;; *) usage;; esac; done
    if jq -e '[.milestones[]|select(.status!="done" and .status!="parked")]|length>0' "$state" >/dev/null; then
      echo "program.sh: cannot close — milestones still open (not done/parked): $(jq -r '[.milestones[]|select(.status!="done" and .status!="parked")|.id]|join(" ")' "$state")" >&2; exit 2
    fi
    # Two done branches that contain neither the other were never seen in one tree.
    if [ -z "$divok" ] && ! jq -e '[.milestones[]|select(.status=="done" and .kind=="integration")]|length>0' "$state" >/dev/null; then
      div=""
      for a in $(jq -r '.milestones[]|select(.status=="done")|.branch' "$state"); do
        for b in $(jq -r '.milestones[]|select(.status=="done")|.branch' "$state"); do
          [ "$a" \< "$b" ] || continue
          git -C "$root" rev-parse --verify -q "$a" >/dev/null && git -C "$root" rev-parse --verify -q "$b" >/dev/null || continue
          git -C "$root" merge-base --is-ancestor "$a" "$b" 2>/dev/null || git -C "$root" merge-base --is-ancestor "$b" "$a" 2>/dev/null || div="$div ${a}<->${b}"
        done
      done
      if [ -n "$div" ]; then
        echo "program.sh: cannot close — done milestones on branches that contain neither the other:$div" >&2
        echo "  the product has never been walked in one tree: add a milestone --kind integration (merge, walk across features, accept), or, when the user said they merge later, close --divergent-ok \"<their words>\" (recorded in decisions.md)" >&2; exit 2
      fi
    fi
    [ -n "$divok" ] && printf '| %s | %s | %s | %s |\n' "$(now)" "closed with divergent done branches" "-" "$divok" >> "$dir/decisions.md"
    # plugins pinned in dispatches vs plugins the scan found installed — what strength was left on the table
    if [ -f "$dir/capabilities.tsv" ]; then
      avail=$(grep -v '^#' "$dir/capabilities.tsv" | awk -F'\t' 'NR>1 && $2!="-" {print $2}' | tr ',' '\n' | sed '/^$/d' | sort -u)
      # a pinned skill path names its plugin; an agent type (AGENT: ccm-work:task-executor) names its plugin before the colon
      used=$( { cat "$dir"/milestones/*/dispatch/*.md "$dir"/milestones/*/brief.md 2>/dev/null | grep -oE '/plugins/cache/[^/]+/[a-z0-9-]+/' | awk -F/ '{print $5}'
                grep -hoE '^AGENT: *[a-z0-9-]+:' "$dir"/milestones/*/dispatch/*.md 2>/dev/null | sed -E 's/^AGENT: *//; s/:$//'; } | sort -u)
      [ -n "$avail" ] && echo "plugins installed per the scan: $(printf '%s\n' "$avail" | wc -l | tr -d ' ') · pinned in a dispatch: $(printf '%s\n' "$used" | sed '/^$/d' | wc -l | tr -d ' ') · never pinned: $(comm -23 <(printf '%s\n' "$avail") <(printf '%s\n' "$used") | tr '\n' ' ')· skills pinned: $(cat "$dir"/milestones/*/dispatch/*.md "$dir"/milestones/*/brief.md 2>/dev/null | grep -oE '/skills/[a-z0-9-]+/(SKILL|references/[a-z0-9-]+/guide)\.md' | sed -E 's#^/skills/##; s#/SKILL\.md$##; s#^.*/references/([a-z0-9-]+)/guide\.md$#\1#' | sort -u | tr '\n' ' ')"
    fi
    [ -f "$dir/suggestions.md" ] && { echo "deferred suggestions ($(grep -cE '^\| [0-9]{4}-' "$dir/suggestions.md")):"; grep -E '^\| [0-9]{4}-' "$dir/suggestions.md" | sed 's/^| //; s/ |$//' | awk -F' \\| ' '{print "  " $2 ": " $3}'; }
    slug=$(jq -r .slug "$state"); at=$(jq -r .created_at "$state" | tr -d ':')
    arch="$dir/archive/$slug-$at"
    mkdir -p "$arch"
    mv "$state" "$arch/program.json"; rm -f "$state.sum"
    # Other plugins' hooks leave .cc-artifacts/ (before 2026-11-14 .claude/) scratch dirs under dispatch/; they are not ccm-work's record.
    find "$dir/milestones" -type d \( -name .cc-artifacts -o -name .claude \) -prune -exec rm -rf {} + 2>/dev/null
    [ -d "$dir/milestones" ] && mv "$dir/milestones" "$arch/milestones"
    # Evidence rows hold absolute paths under $dir/milestones: rewritten to where each file now lives (the harness checks).
    phys=$(cd "$dir" && pwd -P)   # evidence add stores the physical path; $dir may be the logical one (macOS /var vs /private/var)
    # A program copied from .claude/overseer/ keeps the rows recorded before the copy pointing there; their files were copied too.
    legacy=$(cd "$root/.claude/overseer" 2>/dev/null && pwd -P) || legacy=""
    jq --arg a "$dir/milestones/" --arg b "$phys/milestones/" --arg c "${legacy:+$legacy/milestones/}" --arg to "$(cd "$arch" && pwd -P)/milestones/" \
      '(.milestones[].evidence[].file) |= (if startswith($a) then $to + .[($a|length):] elif startswith($b) then $to + .[($b|length):]
        elif $c != "" and startswith($c) then $to + .[($c|length):] else . end)' \
      "$arch/program.json" > "$arch/program.json.tmp" && mv "$arch/program.json.tmp" "$arch/program.json"
    # Moved, not copied: a decisions.md left behind let the next hands-off program pass its ASSUMED gate on this one's rows.
    for f in charter.md discovery.md capabilities.tsv decisions.md suggestions.md; do [ -f "$dir/$f" ] && mv "$dir/$f" "$arch/$f"; done
    mkdir -p "$dir/milestones"
    echo "program closed → $arch (its decisions and suggestions moved there; init may start a new program)";;

  *) usage;;
esac
