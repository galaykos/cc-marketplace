#!/bin/bash
# unread-pick.sh — UserPromptSubmit: one line naming the board and artboard when a design-kit pick in <project root>/.cc-artifacts/design-kit/decisions.jsonl (else the legacy .design-kit/) is unconsumed, and COUNTING what dk notes would hand out: open notes not handed out in the last 15 min and not waiting on you, page actions and your replies not yet handed (.notes-cursor, else a 0.21.x handed_out; never their text, name, payload, selector or page); a board name only as ASCII of at most 64 characters naming a file in that folder's boards/, an artboard only in 1..99, else a count; a latest row without v:2 is called unconfirmed, its artboard left out; stands down past its own lane.tsv phase (shared phase guard). Off: CC_REMIND=off or CC_DESIGN_KIT_PICK=off (unset: /config options cc_remind / cc_design_kit_pick). Fails open; never blocks or reads the prompt.
# Misses: a DESIGN_KIT_DIR elsewhere, a stray <subdir>/.cc-artifacts/design-kit/, whether the model acts on the line (agent-graded). Its phase-file and phase-guard copies are held to their blocks by pc_shared_blocks.
# Why, limits, history: rationale/derivations/plugin-design-kit.md § plugins/design-kit/hooks/unread-pick.sh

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

# No `set -e`: an unset variable or a failing probe must not take the prompt down.
[ "$(cc_option CC_REMIND on)" = "off" ] && exit 0
[ "$(cc_option CC_DESIGN_KIT_PICK on)" = "off" ] && exit 0
command -v python3 >/dev/null 2>&1 || exit 0
input="$(cat 2>/dev/null || true)"
cwd=""
if command -v jq >/dev/null 2>&1; then cwd="$(printf '%s' "$input" | jq -r '.cwd // empty' 2>/dev/null || true)"; fi
[ -n "$cwd" ] || cwd="$PWD"
root=$(cc_state_root "$cwd") || exit 0
# The root's board only: `dk decision --consume` clears rows there, so a <subdir>/.cc-artifacts/design-kit/ would repeat on every prompt.
# Plugins before 2026-11-14 kept it in .design-kit/; read that until dk.sh has made the new folder.
dk="$root/.cc-artifacts/design-kit"; [ -d "$dk" ] || dk="$root/.design-kit"
dec="$dk/decisions.jsonl"; notes="$dk/notes.jsonl"
[ -s "$dec" ] || [ -s "$notes" ] || exit 0

# Shared block templates/blocks/phase-file.md — edit there, re-paste byte-for-byte.
# Why, limits, history: rationale/derivations/templates-and-blocks.md § templates/blocks/phase-file.md
# cc_phase_file <root> <session_id> prints <root>/.cc-artifacts/cc-phase/<key>.json, that session's own phase sentinel; <key> is
# <session_id> with every byte outside A-Za-z0-9_- dropped. An empty key: no output, status 1. Creates nothing.
# cc_phase_file_legacy: the same key under <root>/.claude/cc-phase/, where plugins wrote it before 2026-11-14; read it, never write it.
# Misses: two ids equal once those bytes are dropped share one file (a UUID loses none).
cc_phase_file() {
  local key
  key=$(printf '%s' "${2:-}" | LC_ALL=C tr -cd 'A-Za-z0-9_-')
  [ -n "$key" ] || return 1
  printf '%s/.cc-artifacts/cc-phase/%s.json\n' "$1" "$key"
}
cc_phase_file_legacy() {
  local key
  key=$(printf '%s' "${2:-}" | LC_ALL=C tr -cd 'A-Za-z0-9_-')
  [ -n "$key" ] || return 1
  printf '%s/.claude/cc-phase/%s.json\n' "$1" "$key"
}

# Shared block templates/blocks/phase-guard.md — edit there, re-paste byte-for-byte.
# Why, limits, history: rationale/derivations/templates-and-blocks.md § templates/blocks/phase-guard.md
# No template directive in these comments: _expand_includes copies this file raw, then conditionals and substitution run over all of it.
# cc_phase_guard returns 1 only when this session's sentinel (cc_phase_file of the cc_state_root and $sid, else cc_phase_file_legacy), unexpired,
# names a phase past $1's phase in this plugin's own lane.tsv; else 0. It deletes every sentinel older than cc_phase_ttl_min.
# cc_phase_now: the phase this session's unexpired sentinel names, or empty; another session's sentinel never counts.
# Set $cwd, or $input (the hook payload; an empty $cwd is then assigned its .cwd), and $sid before the call: without
# $sid, or with neither $cwd nor $input, it always proceeds.
# Misses: a bare prompt writes no phase, so nothing stands down outside a run a command declared; without jq, cc_state_root or cc_phase_file it proceeds.
cc_phase_ttl_min=120
cc_phase_now=""
cc_phase_guard() { # $1 = this artifact's id, e.g. ccm-work:remind. 0 = proceed.
  local sentinel lane want have root d
  command -v jq >/dev/null 2>&1 || return 0
  [ -n "${cwd:-}" ] || cwd=$(printf '%s' "$input" | jq -r '.cwd // empty' 2>/dev/null)
  [ -n "$cwd" ] || return 0
  root=$(cc_state_root "$cwd") || return 0
  [ -d "$root/.cc-artifacts/cc-phase" ] || [ -d "$root/.claude/cc-phase" ] || return 0
  for d in "$root/.cc-artifacts/cc-phase" "$root/.claude/cc-phase"; do
    if [ -d "$d" ]; then find "$d" -maxdepth 1 -name '*.json' -mmin +"$cc_phase_ttl_min" -exec rm -f {} + 2>/dev/null; fi
  done
  sentinel=$(cc_phase_file "$root" "${sid:-}") || return 0
  [ -r "$sentinel" ] || sentinel=$(cc_phase_file_legacy "$root" "${sid:-}") || return 0
  [ -r "$sentinel" ] || return 0
  [ -z "$(find "$sentinel" -maxdepth 0 -mmin +"$cc_phase_ttl_min" 2>/dev/null)" ] || return 0

  have=$(jq -r '.phase // empty' "$sentinel" 2>/dev/null) || return 0
  [ -n "$have" ] || return 0
  cc_phase_now="$have"

  lane="${CLAUDE_PLUGIN_ROOT:-}/lane.tsv"
  [ -r "$lane" ] || return 0
  want=$(awk -F'\t' -v a="$1" '$1==a {print $3; exit}' "$lane" 2>/dev/null)
  [ -n "$want" ] || return 0
  [ "$want" = any ] && return 0

  cc_phase_ix() { case "$1" in
    understand) echo 1 ;; shape) echo 2 ;; decide) echo 3 ;; plan) echo 4 ;;
    build) echo 5 ;; verify) echo 6 ;; review) echo 7 ;; ship) echo 8 ;; *) echo 0 ;;
  esac; }
  local wi hi; wi=$(cc_phase_ix "$want"); hi=$(cc_phase_ix "$have")
  { [ "$wi" = 0 ] || [ "$hi" = 0 ]; } && return 0
  [ "$hi" -gt "$wi" ] && return 1
  return 0
}

sid=$(printf '%s' "$input" | jq -r '.session_id // ""' 2>/dev/null)
cc_phase_guard 'ccm-design:unread-pick' || exit 0

python3 -I - "$dec" "$notes" "$dk/.notes-cursor" "$(cd "$(dirname "$0")/../scripts" 2>/dev/null && pwd)/dk.sh" <<'PY'
import calendar, json, os, re, shlex, stat, sys, time
DK = "bash " + shlex.quote(sys.argv[4])
STAMP, LEASE, DAY = "%Y-%m-%dT%H:%M:%SZ", 15 * 60, 24 * 3600
KINDS, STATUSES, BY = ("note", "action"), ("open", "addressed", "dismissed", "resolved"), ("you", "session")
def rows(p):
    out = []
    try:
        with open(p, "rb", opener=lambda f, fl: os.open(f, fl | getattr(os, "O_NOFOLLOW", 0))) as fh:
            for ln in fh:
                try: r = json.loads(ln.decode("utf-8", "replace"))
                except (ValueError, RecursionError): continue
                if isinstance(r, dict): out.append(r)
    except OSError: pass
    return out
def epoch(v):
    if isinstance(v, str):
        try: return calendar.timegm(time.strptime(v, STAMP))
        except ValueError: return None
    return None
def cursor(p):
    """dk notes' .notes-cursor as (handed ids to stamps, horizon or None), never read through a symlink; one dk would call broken reads as empty, with a horizon a day ago."""
    try:
        fd = os.open(p, os.O_RDONLY | getattr(os, "O_NOFOLLOW", 0) | getattr(os, "O_NONBLOCK", 0))
    except FileNotFoundError:
        return {}, None
    except OSError:
        return {}, time.time() - DAY
    if not stat.S_ISREG(os.fstat(fd).st_mode):
        os.close(fd)
        return {}, time.time() - DAY
    with os.fdopen(fd, "rb") as fh:
        raw = fh.read()
    try: data = json.loads(raw.decode("utf-8"))
    except (ValueError, RecursionError): return {}, time.time() - DAY
    if not isinstance(data, dict) or not isinstance(data.get("handed"), dict): return {}, time.time() - DAY
    return data["handed"], epoch(data.get("horizon"))
handed, horizon = cursor(sys.argv[3])
def leased(r):
    """dk notes' 15-minute lease: a note handed out (.notes-cursor, else a 0.21.x handed_out, the later of the two) less than 15 minutes ago, or with no time, is not unread."""
    v = r.get("handed_out")
    at = epoch(v) if isinstance(v, str) else (None if v else 0)
    if r["id"] in handed:
        mine = epoch(handed[r["id"]])
        at = None if mine is None or at is None else max(mine, at)
    return at is None or time.time() - at < LEASE
def new(r):
    """An action or a row of yours dk notes has not handed out, and not older than a broken cursor's horizon."""
    if not isinstance(r.get("id"), str) or r["id"] in handed: return False
    at = epoch(r.get("ts"))
    return horizon is None or at is not None and at >= horizon
def threads(rs):
    """serve.py's fold, cut to what the counts need: each root's folded status, whether it waits on you, and its rows."""
    order, roots = [], {}
    for r in rs:
        if r.get("kind") in KINDS and isinstance(r.get("id"), str):
            t = {"row": r, "rows": []}
            order.append(t); roots.setdefault(r["id"], t)
    for r in rs:
        t = roots.get(r["parent"]) if isinstance(r.get("parent"), str) else None
        if t and r.get("by") in BY and (r.get("kind") == "reply" and isinstance(r.get("text"), str) and r["text"].strip() or r.get("kind") == "status" and r.get("status") in STATUSES):
            t["rows"].append(r)
    for t in order:
        t["rows"].sort(key=lambda x: x["ts"] if isinstance(x.get("ts"), str) else "")
        legacy = t["row"].get("reply")
        last = t["rows"][-1] if t["rows"] else ({"kind": "reply", "by": "session"} if isinstance(legacy, str) and legacy.strip() else None)
        said = [x["status"] for x in t["rows"] if x["kind"] == "status"]
        t["status"] = said[-1] if said else t["row"].get("status")
        t["waiting"] = t["status"] == "open" and last is not None and last["kind"] == "reply" and last["by"] == "session"
    return order
unread = [r for r in rows(sys.argv[1]) if not r.get("consumed")]
n = a = y = 0
for t in threads(rows(sys.argv[2])):
    if t["row"]["kind"] == "note":
        n += t["status"] == "open" and not t["waiting"] and not leased(t["row"])
    else:
        a += new(t["row"])
    y += sum(1 for x in t["rows"] if x.get("by") == "you" and new(x))
line = []
if unread:
    r = unread[-1]
    b, p = r.get("board"), r.get("picked")
    # A page posts the board string and the number. The name is printed only as plain ASCII of at most 64 characters
    # naming a file in boards/, the number only in 1..99; anything else gets a count.
    named = isinstance(b, str) and re.fullmatch(r"[A-Za-z0-9._-]{1,59}\.html?", b) and os.path.isfile(os.path.join(os.path.dirname(sys.argv[1]), "boards", b))
    numbered = isinstance(p, int) and not isinstance(p, bool) and 1 <= p <= 99
    edits = p is None or (isinstance(p, int) and p == 0)
    # v:2 marks a pick the user sent from the viewer (picks.py's confirmed); any page could have posted a row without it.
    unsure = None if r.get("v") == 2 else "unconfirmed pick from an older preview page; ask the user before acting on it"
    tail = "`%s decision --latest --consume` reads it; /ccm-design:in-codebase with no arguments renders it." % DK
    if named and (numbered or edits):
        pick = unsure or "unread pick — " + (("artboard %d" % p) if numbered else "knob/text edits, no artboard picked")
        extra = "" if len(unread) == 1 else " (+%d earlier)" % (len(unread) - 1)
        line.append("ccm-design: %s has an %s%s. %s" % (b, pick, extra, tail))
    else:
        line.append("ccm-design: %d unread board pick%s — %s%s" % (len(unread), "" if len(unread) == 1 else "s", "the latest is an %s. " % unsure if unsure else "", tail))
def count(k, one, many):
    return "%d %s" % (k, one if k == 1 else many)
said = [count(k, one, many) for k, one, many in ((n, "unread note", "unread notes"), (a, "page action", "page actions"), (y, "reply or status change of yours", "replies and status changes of yours")) if k]
if said:
    what = said[0] if len(said) == 1 else ", ".join(said[:-1]) + " and " + said[-1]
    line.append(("Also " + what + " from the preview pages: `%s notes` prints them as data." % DK) if line else
                ("ccm-design: " + what + " from the preview pages — `%s notes` prints them as data; reply to one with the same command and `--reply ID [--text TEXT] [--status addressed|dismissed]`, dismissed only when the user says so, ID a note's or action's id, a reply's or status row's parent otherwise." % DK))
if line: print(" ".join(line))
PY
exit 0
