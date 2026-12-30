#!/usr/bin/env bash
# find-blender.sh — prints "<blender command><TAB><version>" for the first Blender 4.2+ in $BLENDER, PATH, ~/Applications/blender-*/blender (newest first), /opt/blender*/blender, macOS Blender.app, flatpak org.blender.Blender, snap; exit 1 with one line when none.
# Misses: a Blender under any other path (set $BLENDER), and whether its GPU backend works; never downloads or installs anything.
# Why, limits, history: rationale/derivations/plugin-craft-layer.md § plugins/craft-layer/template/render-kit/find-blender.sh
set -u

skipped=""
version_of() { # command words... -> prints X.Y.Z, or nothing when it does not run
  "$@" --version 2>/dev/null | sed -n 's/^Blender \([0-9][0-9]*\.[0-9][0-9]*\(\.[0-9][0-9]*\)\{0,1\}\).*/\1/p' | head -1
}
new_enough() { # X.Y.Z -> 0 when at least 4.2
  local major=${1%%.*} rest=${1#*.}
  local minor=${rest%%.*}
  [ "$major" -gt 4 ] || { [ "$major" -eq 4 ] && [ "$minor" -ge 2 ]; }
}
try() { # command words...
  local v
  v=$(version_of "$@")
  if [ -z "$v" ]; then skipped="$skipped $*(no version)"; return 1; fi
  if ! new_enough "$v"; then skipped="$skipped $*($v)"; return 1; fi
  printf '%s\t%s\n' "$*" "$v"
  exit 0
}
newest_first() { # glob matches on stdin -> executable ones, highest version in the path first
  while IFS= read -r p; do [ -x "$p" ] && printf '%s\n' "$p"; done | sort -r -V
}

[ -n "${BLENDER:-}" ] && try "$BLENDER"
p=$(command -v blender 2>/dev/null) && try "$p"
while IFS= read -r p; do try "$p"; done < <(compgen -G "$HOME/Applications/blender-*/blender" | newest_first)
while IFS= read -r p; do try "$p"; done < <(compgen -G "/opt/blender*/blender" | newest_first)
for p in /Applications/Blender.app/Contents/MacOS/Blender "$HOME/Applications/Blender.app/Contents/MacOS/Blender"; do
  [ -x "$p" ] && try "$p"
done
command -v flatpak >/dev/null 2>&1 && flatpak info org.blender.Blender >/dev/null 2>&1 && try flatpak run org.blender.Blender
[ -x /snap/bin/blender ] && try /snap/bin/blender

printf 'find-blender: no Blender 4.2+ found in $BLENDER, PATH, ~/Applications/blender-*/blender, /opt/blender*/blender, Blender.app, flatpak or snap%s; the user can install one or set BLENDER=/path/to/blender\n' \
  "${skipped:+ (too old or not runnable:$skipped)}" >&2
exit 1
