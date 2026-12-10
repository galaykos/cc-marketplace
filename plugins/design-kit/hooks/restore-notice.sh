#!/bin/bash
# restore-notice.sh — UserPromptSubmit: for each row of <project root>/.cc-artifacts/design-kit/restores.jsonl with told:false, once, in every phase: "design-kit: the user restored <slug> to v<N>; re-read its source before editing.", or for a source:false row "… to v<N> (its bundle only: .src/<slug>/ still holds the newer source, …); ask before editing." where the row says .src/<slug>/ was there, else "(its bundle only: its source was not restored and still sits where it was bundled from, …)" (slug only as [a-z0-9-]{1,64}, N only a positive integer, else a count), said only after the rows are put back with told:true by one rename under .restores.lock; a file it cannot read or rewrite, or a link, gives no line. Off: CC_REMIND=off or CC_DESIGN_KIT_PICK=off (unset: /config options cc_remind / cc_design_kit_pick). Fails open; never blocks or reads the prompt.
# Misses: a DESIGN_KIT_DIR elsewhere, a stray <subdir>/.cc-artifacts/design-kit/, a writer that appends without .restores.lock while the rows are rewritten (its row is lost), whether the model re-reads the source (agent-graded).
# Why, limits, history: rationale/derivations/plugin-design-kit.md § plugins/design-kit/hooks/restore-notice.sh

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

# No set -e: an unset variable or a failing probe must not take the prompt down.
[ "$(cc_option CC_REMIND on)" = "off" ] && exit 0
[ "$(cc_option CC_DESIGN_KIT_PICK on)" = "off" ] && exit 0
command -v python3 >/dev/null 2>&1 || exit 0
input="$(cat 2>/dev/null || true)"
cwd=""; if command -v jq >/dev/null 2>&1; then cwd="$(printf '%s' "$input" | jq -r '.cwd // empty' 2>/dev/null || true)"; fi; [ -n "$cwd" ] || cwd="$PWD"
root=$(cc_state_root "$cwd") || exit 0
restores="$root/.cc-artifacts/design-kit/restores.jsonl"
[ -s "$restores" ] || exit 0

python3 -I - "$restores" <<'PY'
import json, os, re, sys, tempfile, time
try:
    import fcntl
except ImportError:
    fcntl = None
def restored(p):
    """One sentence per restores.jsonl row with told:false, said once: the file goes back with every such row told:true, by one rename under .restores.lock (versions.py appends under it), before anything is said; [] when it cannot be read or put back."""
    folder = os.path.dirname(p)
    try:
        lock = os.open(os.path.join(folder, ".restores.lock"), os.O_RDWR | os.O_CREAT | getattr(os, "O_NOFOLLOW", 0), 0o600)
    except OSError:
        return []
    try:
        if fcntl:
            for _ in range(20):  # 1 s at most: a restore never holds up a prompt
                try:
                    fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
                    break
                except OSError:
                    time.sleep(0.05)
            else:
                return []
        try:
            with open(p, "rb", opener=lambda f, fl: os.open(f, fl | getattr(os, "O_NOFOLLOW", 0))) as fh:
                lines = fh.read().decode("utf-8").splitlines()
        except (OSError, UnicodeDecodeError):
            return []
        said, unnamed, kept = [], 0, []
        for ln in lines:
            try:
                r = json.loads(ln)
            except ValueError:
                kept.append(ln)
                continue
            if isinstance(r, dict) and r.get("told") is False:
                s, v = r.get("slug"), r.get("from")
                # A planted row: the slug and the number are printed only as a slug and a positive integer; anything else is counted.
                if isinstance(s, str) and re.fullmatch(r"[a-z0-9-]{1,64}", s) and isinstance(v, int) and not isinstance(v, bool) and v > 0:
                    if r.get("source") is False and r.get("src_folder") is True:
                        said.append("design-kit: the user restored %s to v%d (its bundle only: .src/%s/ still holds the newer source, and editing it replaces the restored page); ask before editing." % (s, v, s))
                    elif r.get("source") is False:
                        said.append("design-kit: the user restored %s to v%d (its bundle only: its source was not restored and still sits where it was bundled from, and editing it replaces the restored page); ask before editing." % (s, v))
                    else:
                        said.append("design-kit: the user restored %s to v%d; re-read its source before editing." % (s, v))
                else:
                    unnamed += 1
                r["told"] = True
                ln = json.dumps(r)
            kept.append(ln)
        if not said and not unnamed:
            return []
        try:
            fd, tmp = tempfile.mkstemp(prefix=".restores.jsonl.", dir=folder)
        except OSError:
            return []
        try:
            with os.fdopen(fd, "w", encoding="utf-8") as fh:
                fh.write("".join(l + "\n" for l in kept))
            os.replace(tmp, p)
        except OSError:
            try:
                os.unlink(tmp)
            except OSError:
                pass
            return []
        if unnamed:
            said.append("design-kit: %d restore%s made in the viewer; re-read the source of each restored artifact before editing." % (unnamed, "" if unnamed == 1 else "s"))
        return said
    finally:
        os.close(lock)
said = restored(sys.argv[1])
if said:
    print(" ".join(said))
PY
exit 0
