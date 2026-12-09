#!/usr/bin/env bash
# preview-cleanup.sh [--verify] [project-root] — removes every design-preview scratch artifact carrying the __design-preview__ marker, strips marker lines from routes/web.php, then verifies none remains (exit 1 if any does; exit 2 bad root); --verify searches only.
# Misses: a scratch file renamed without the marker — why the skill forbids renaming scratch artifacts; nothing under a .cc-artifacts/, taskmaster-docs/ or node_modules/ at any depth or the top-level vendor/ is searched or removed (ledgers and specs quote the scratch path); the strip rewrites routes/web.php in place, so a crash mid-write can leave it short.
# Why, limits, history: rationale/derivations/plugin-taskmaster.md § plugins/taskmaster/scripts/preview-cleanup.sh
set -u
MARKER="__design-preview__"
verify_only=0; root="."
for a in "$@"; do
  case "$a" in
    --verify) verify_only=1 ;;
    -*) echo "cleanup: unknown option '$a'"; exit 2 ;;
    *) root="$a" ;;
  esac
done
cd "$root" || { echo "cleanup: bad root '$root'"; exit 2; }

# Never searched or removed, by both scan and list_hits: VCS internals, installed dependencies and the ledgers and specs that quote the scratch path, at any depth (a monorepo package keeps its own .cc-artifacts/), and the top-level vendor/.
SKIP_DIRS=".git .cc-artifacts taskmaster-docs node_modules"
scan() {
  local prune=() d
  for d in $SKIP_DIRS; do prune+=(-name "$d" -o); done
  find . \( "${prune[@]}" -path ./vendor \) -prune -o -name "*${MARKER}*" -print 2>/dev/null
}

list_hits() {
  # Tracked or not, every path or file content carrying the marker, excluding the dirs above and this plugin's own shipped files.
  local exclude=() d
  for d in $SKIP_DIRS; do exclude+=(--exclude-dir="$d"); done
  { scan
    # vendor is filtered from the output, not by --exclude-dir: that skips it at any depth, scan prunes only ./vendor.
    grep -rIl "${exclude[@]}" -- "$MARKER" . 2>/dev/null
  } | grep -v "plugins/taskmaster" | grep -v '^\./vendor/' | sort -u
}

if [[ $verify_only -eq 0 ]]; then
  # Known artifact shapes from the skill: scratch HTML entries, scratch src dir, Blade view, scratch route file.
  scan \
    | grep -v "plugins/taskmaster" \
    | while IFS= read -r p; do rm -rf "$p" && echo "removed: $p"; done
  # The one permitted touch of an existing file: the require/marker line in routes/web.php (Laravel path).
  if [[ -f routes/web.php ]] && grep -q -- "$MARKER" routes/web.php; then
    # Written back in place (cat >, not mv): the file keeps its mode, owner and symlink; grep -v exits 1 when no line is left, which is still a strip.
    tmp=$(mktemp) && { grep -v -- "$MARKER" routes/web.php > "$tmp"; [[ $? -le 1 ]]; } \
      && cat "$tmp" > routes/web.php && echo "stripped: routes/web.php marker line(s)"
    rm -f "$tmp"
  fi
fi

left=$(list_hits)
if [[ -n "$left" ]]; then
  echo "cleanup: artifacts REMAIN:"; printf '%s\n' "$left"
  exit 1
fi
echo "cleanup: verified clean — no ${MARKER} artifact remains"
exit 0
