#!/usr/bin/env bash
# board-export.sh <board.html> --png [--board N] | --pdf | --which — --png writes <board>-board-N.png beside the file for each artboard (every one unless --board names one) at the size its <meta name="design-kit-board" content="N:WxH"> gives, #board=N isolating it; --pdf prints the whole board, one artboard per page, to <board>.pdf; both through page-export.py; its header gives the sandbox, network and throwaway rules; the folder it serves is $DESIGN_KIT_DIR, else dk.sh's (.cc-artifacts/design-kit at the project root). --which prints the browser it would use and exits: $DESIGN_KIT_BROWSER; google-chrome, chromium, chromium-browser, microsoft-edge, chrome on PATH; the macOS app bundles for Chrome, Chromium, Edge; a Playwright-installed Chromium under ~/Library/Caches or ~/.cache/ms-playwright. Exit 0 written, 2 usage, 3 no browser (the exact install hint) or no python3, 4 the browser failed or wrote nothing (the PNGs written before it stay, their paths printed).
# Misses: Safari and Firefox; scaling (PNGs are 1x at frame size); what page-export.py's header names. Harness: scripts/__tests__/board-export.test.sh.
# Why, limits, history: rationale/derivations/plugin-design-kit.md § plugins/design-kit/scripts/board-export.sh
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"

usage() { sed -n '2,3p' "$0"; }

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

# dk_dir exports dk.sh's DESIGN_KIT_DIR when the caller set none, so an export is served by the folder dk serves
dk_dir() {
  if [ -z "${DESIGN_KIT_DIR:-}" ]; then
    local root; root="$(cc_state_root "$PWD")" || root="$PWD"
    if [ "$root" = "$PWD" ]; then DESIGN_KIT_DIR=".cc-artifacts/design-kit"; else DESIGN_KIT_DIR="$root/.cc-artifacts/design-kit"; fi
  fi
  export DESIGN_KIT_DIR
}

find_browser() {
  if [ -n "${DESIGN_KIT_BROWSER:-}" ]; then
    [ -x "$DESIGN_KIT_BROWSER" ] && { echo "$DESIGN_KIT_BROWSER"; return 0; }
    return 1
  fi
  local c
  for c in google-chrome chromium chromium-browser microsoft-edge chrome; do
    command -v "$c" >/dev/null 2>&1 && { command -v "$c"; return 0; }
  done
  for c in "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" \
           "/Applications/Chromium.app/Contents/MacOS/Chromium" \
           "/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge" \
           "$HOME/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"; do
    [ -x "$c" ] && { echo "$c"; return 0; }
  done
  for c in "$HOME"/Library/Caches/ms-playwright/chromium-*/chrome-mac*/Chromium.app/Contents/MacOS/Chromium \
           "$HOME"/.cache/ms-playwright/chromium-*/chrome-linux*/chrome; do
    [ -x "$c" ] && { echo "$c"; return 0; }
  done
  return 1
}

board=""; mode=""; which_only=0; only=""
while [ $# -gt 0 ]; do
  case "$1" in
    --png) mode=png ;;
    --pdf) mode=pdf ;;
    --board) only="$2"; shift ;;
    --which) which_only=1 ;;
    -h|--help) usage; exit 0 ;;
    -*) echo "board-export: unknown flag $1" >&2; exit 2 ;;
    *) board="$1" ;;
  esac
  shift
done

if ! browser="$(find_browser)"; then
  cat >&2 <<'EOF'
board-export: no Chromium-family browser found.
  Install one of:
    macOS   brew install --cask google-chrome      (or chromium, microsoft-edge)
    Debian  sudo apt install chromium
    any     npx playwright install chromium         (then re-run; the cache path is probed)
  Or point DESIGN_KIT_BROWSER at an executable.
  Without one: open the board in any browser and print to PDF; the print CSS gives one artboard per page.
EOF
  exit 3
fi
[ "$which_only" = 1 ] && { echo "$browser"; exit 0; }

[ -n "$board" ] && [ -f "$board" ] || { echo "board-export: board.html path required" >&2; usage >&2; exit 2; }
[ -n "$mode" ] || { echo "board-export: choose --png or --pdf" >&2; exit 2; }
command -v python3 >/dev/null 2>&1 || { echo "board-export: python3 is required for --png and --pdf (https://www.python.org)" >&2; exit 3; }
dk_dir
abs="$(cd "$(dirname "$board")" && pwd)/$(basename "$board")"
stem="${abs%.html}"

if [ "$mode" = pdf ]; then
  out="$stem.pdf"
  python3 -I "$here/page-export.py" --browser "$browser" --kind pdf --out "$out" "$abs" || exit $?
  [ -s "$out" ] || { echo "board-export: no PDF written" >&2; exit 4; }
  echo "$out"
  exit 0
fi

metas="$(grep -oE 'name="design-kit-board" content="[0-9]+:[0-9]+x[0-9]+"' "$abs" | grep -oE '[0-9]+:[0-9]+x[0-9]+' || true)"
[ -n "$metas" ] || { echo "board-export: no design-kit-board meta tags in $board — was it built by board-build.py?" >&2; exit 2; }
written=0
while IFS= read -r m; do
  n="${m%%:*}"; size="${m#*:}"; w="${size%x*}"; h="${size#*x}"
  [ -n "$only" ] && [ "$only" != "$n" ] && continue
  out="$stem-board-$n.png"
  python3 -I "$here/page-export.py" --browser "$browser" --kind png --board "$n" --width "$w" --height "$h" --out "$out" "$abs" || exit $?
  [ -s "$out" ] || { echo "board-export: no PNG written for artboard $n" >&2; exit 4; }
  echo "$out"; written=$((written + 1))
done <<< "$metas"
[ "$written" -gt 0 ] || { echo "board-export: artboard $only not in this board" >&2; exit 2; }
