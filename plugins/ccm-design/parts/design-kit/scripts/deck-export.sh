#!/usr/bin/env bash
# deck-export.sh <deck.html> --pdf|--pptx [--out <file>] — --pdf prints the deck (its print CSS is one 1280x720 page per slide) through page-export.py; its header gives the sandbox, network and throwaway rules; the folder it serves is $DESIGN_KIT_DIR, else dk.sh's (.cc-artifacts/design-kit at the project root); the browser is $DESIGN_KIT_BROWSER if set, else the first found of Chrome / Chromium / Edge / Brave on macOS and Linux paths, else a Playwright-installed chromium. --pptx runs deck-export-pptx.mjs with pptxgenjs from .cc-artifacts/design-kit/.cache/node_modules (at the git root, or under $DESIGN_KIT_DIR), installed ONLY when DESIGN_KIT_PPTX_INSTALL=1, which the command sets after the user consented. Exit 0 written · 2 usage · 3 a tool is missing (stderr says exactly what to install or which consent is needed) · 4 the tool ran and produced nothing usable.
# Misses: whether the PDF looks right (open it); what page-export.py's header names. Harness: scripts/__tests__/deck-export.test.sh.
# Why, limits, history: rationale/derivations/plugin-design-kit.md § plugins/design-kit/scripts/deck-export.sh
set -euo pipefail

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

deck=""; mode=""; out=""
while [ $# -gt 0 ]; do
  case "$1" in
    --pdf|--pptx) mode="${1#--}" ;;
    --out) out="$2"; shift ;;
    -h|--help) usage; exit 0 ;;
    -*) echo "deck-export: unknown flag $1" >&2; exit 2 ;;
    *) deck="$1" ;;
  esac
  shift
done
[ -n "$deck" ] && [ -n "$mode" ] || { echo "usage: deck-export.sh <deck.html> --pdf|--pptx [--out <file>]" >&2; exit 2; }
[ -f "$deck" ] || { echo "deck-export: no such deck: $deck" >&2; exit 2; }
[ -n "$out" ] || out="${deck%.html}.$mode"
here="$(cd "$(dirname "$0")" && pwd)"

find_browser() {
  if [ -n "${DESIGN_KIT_BROWSER:-}" ]; then
    [ -x "$DESIGN_KIT_BROWSER" ] && { echo "$DESIGN_KIT_BROWSER"; return 0; }
    return 1
  fi
  local c
  for c in \
    "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" \
    "/Applications/Chromium.app/Contents/MacOS/Chromium" \
    "/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge" \
    "/Applications/Brave Browser.app/Contents/MacOS/Brave Browser" \
    google-chrome google-chrome-stable chromium chromium-browser microsoft-edge brave-browser; do
    if [ -x "$c" ]; then echo "$c"; return 0; fi
    if command -v "$c" >/dev/null 2>&1; then command -v "$c"; return 0; fi
  done
  for c in "$HOME/Library/Caches/ms-playwright"/chromium-*/chrome-mac*/Chromium.app/Contents/MacOS/Chromium \
           "$HOME/.cache/ms-playwright"/chromium-*/chrome-linux*/chrome; do
    [ -x "$c" ] && { echo "$c"; return 0; }
  done
  return 1
}

case "$mode" in
  pdf)
    browser="$(find_browser)" || {
      cat >&2 <<'EOF'
deck-export: no Chromium-family browser found for --pdf.
  Install one of: Google Chrome (https://www.google.com/chrome/), Chromium, Microsoft Edge, Brave,
  or `npx playwright install chromium`, or point DESIGN_KIT_BROWSER at a browser binary.
  Without one, open the deck in any browser and press P — the print dialog's "Save as PDF" is the same output.
EOF
      exit 3
    }
    command -v python3 >/dev/null 2>&1 || { echo "deck-export: python3 is required for --pdf (https://www.python.org)" >&2; exit 3; }
    dk_dir
    python3 -I "$here/page-export.py" --browser "$browser" --kind pdf --out "$out" "$deck" || exit $?
    [ -s "$out" ] && head -c 4 "$out" | grep -q '%PDF' || { echo "deck-export: browser produced no PDF at $out" >&2; exit 4; }
    echo "deck-export: $out"
    ;;
  pptx)
    command -v node >/dev/null 2>&1 || { echo "deck-export: node is required for --pptx (https://nodejs.org)" >&2; exit 3; }
    # $DESIGN_KIT_DIR from dk.sh, else .cc-artifacts/design-kit at the git root — not under a
    # subdirectory the shell cd'd into, where a second pptxgenjs install would land
    cache="${DESIGN_KIT_DIR:-$(git rev-parse --show-cdup 2>/dev/null || true).cc-artifacts/design-kit}/.cache"
    if [ ! -d "$cache/node_modules/pptxgenjs" ]; then
      if [ "${DESIGN_KIT_PPTX_INSTALL:-0}" != "1" ]; then
        cat >&2 <<EOF
deck-export: --pptx needs the pptxgenjs npm package, not installed yet.
  It goes into $cache/node_modules (this project only, never global) — rerun with
  DESIGN_KIT_PPTX_INSTALL=1 once the user has agreed to that download.
EOF
        exit 3
      fi
      mkdir -p "$cache"
      [ -f "$cache/package.json" ] || printf '{"name":"design-kit-cache","private":true}\n' > "$cache/package.json"
      ( cd "$cache" && npm install --silent --no-audit --no-fund pptxgenjs >/dev/null ) \
        || { echo "deck-export: npm install pptxgenjs failed in $cache" >&2; exit 3; }
    fi
    NODE_PATH="$(cd "$cache/node_modules" && pwd)" node "$here/deck-export-pptx.mjs" "$deck" "$out" \
      || { echo "deck-export: pptx conversion failed" >&2; exit 4; }
    [ -s "$out" ] || { echo "deck-export: no file written at $out" >&2; exit 4; }
    echo "deck-export: $out"
    ;;
esac
