#!/usr/bin/env bash
# render.sh — runs one render-kit scene in headless Blender from the project root, converts every PNG it renders to WebP in <out-dir>, prints each size against a per-file budget, and records each WebP in the project's provenance manifest (origin first-party, source = the scene script).
# Misses: art quality (open the PNGs), whether a page uses the files, and a manifest outside the working directory unless --manifest names it.
# Why, limits, history: rationale/derivations/plugin-craft-layer.md § plugins/craft-layer/template/render-kit/render.sh
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
usage='usage: render.sh [--size N] [--samples N] [--device auto|gpu|cpu] [--quality 0-100] [--png DIR] [--manifest FILE | --no-manifest] scene.py out-dir [scene args...]'
die() { printf 'render.sh: %s\n' "$*" >&2; exit 1; }

size="" samples="" device="" quality=90 png_dir="" manifest="" record=1
while [ $# -gt 0 ]; do
  case $1 in
    --size|--samples|--device|--quality|--png|--manifest)
      [ $# -ge 2 ] || die "$1 needs a value"
      case $1 in
        --size) size=$2 ;; --samples) samples=$2 ;; --device) device=$2 ;;
        --quality) quality=$2 ;; --png) png_dir=$2 ;; --manifest) manifest=$2 ;;
      esac
      shift 2 ;;
    --no-manifest) record=0; shift ;;
    -h|--help) printf '%s\n' "$usage"; exit 0 ;;
    -*) die "unknown option $1; $usage" ;;
    *) break ;;
  esac
done
[ $# -ge 2 ] || die "$usage"
scene=$1 out=$2
shift 2
[ "${1:-}" = -- ] && shift
[ -f "$scene" ] || die "scene $scene not found"

if command -v ffmpeg >/dev/null 2>&1 && ffmpeg -hide_banner -encoders 2>/dev/null | grep ' libwebp ' >/dev/null; then encoder=ffmpeg
elif command -v cwebp >/dev/null 2>&1; then encoder=cwebp
else die "no WebP encoder: ffmpeg built with libwebp, or cwebp, is needed; ask the user before installing one"
fi
found=$(bash "$here/find-blender.sh") || exit 1
blender=${found%%$'\t'*} version=${found##*$'\t'}
if [ -x "$blender" ]; then bl=("$blender"); else read -r -a bl <<< "$blender"; fi

scene_name=$(basename "${scene%.py}")
png_dir=${png_dir:-.cc-artifacts/craft-layer/renders/$scene_name}
mkdir -p "$png_dir" "$out"
list=$(mktemp) log=$(mktemp)
trap 'rm -f "$list" "$log"' EXIT
started=$(date +%s)
if ! RENDER_KIT="$here" RENDER_OUT="$png_dir" RENDER_LIST="$list" RENDER_SIZE="$size" RENDER_SAMPLES="$samples" \
     RENDER_DEVICE="$device" "${bl[@]}" -b --factory-startup --python-exit-code 1 \
     --python-expr 'import os, sys; sys.dont_write_bytecode = True; sys.path.insert(0, os.environ["RENDER_KIT"])' -P "$scene" -- ${@+"$@"} >"$log" 2>&1; then
  tail -n 25 "$log" >&2
  die "Blender $version failed on $scene (its last lines above)"
fi
grep '^render-kit:' "$log" || true
printf 'render.sh: Blender %s, %ss wall clock\n' "$version" "$(( $(date +%s) - started ))"
[ -s "$list" ] || die "$scene rendered nothing through kit.render(), so there is nothing to convert"

relative() { case $1 in "$PWD"/*) printf '%s' "${1#"$PWD"/}" ;; *) printf '%s' "${1#./}" ;; esac; }
source_ref=$(relative "$scene")
if [ "$record" = 1 ] && [ -z "$manifest" ]; then
  manifest=$(for f in *; do [ -f "$f" ] && printf '%s\n' "$f"; done | grep -iE '^(ASSETS|CREDITS|PROVENANCE|THIRD-PARTY-NOTICES)(\.(md|txt|json))?$' | head -1 || true)
  if [ -z "$manifest" ]; then manifest=ASSETS.md; printf '# Asset provenance\n\n' > "$manifest"; fi
fi
record_md() { # ref
  local line="- ref: $1 · origin: first-party · licence-class: first-party · source: $source_ref · tool: Blender $version (render-kit)"
  if grep -qF -- "- ref: $1 · " "$manifest"; then
    local tmp; tmp=$(mktemp)
    KEY="- ref: $1 · " LINE="$line" awk 'index($0, ENVIRON["KEY"]) == 1 { print ENVIRON["LINE"]; next } { print }' "$manifest" > "$tmp"
    cat "$tmp" > "$manifest"; rm -f "$tmp"
  else
    if [ -s "$manifest" ] && [ -n "$(tail -c 1 "$manifest")" ]; then printf '\n' >> "$manifest"; fi
    printf '%s\n' "$line" >> "$manifest"
  fi
}
record_json() { # ref
  command -v python3 >/dev/null 2>&1 || die "$manifest is JSON and python3 is not installed to edit it; record $1 by hand"
  python3 - "$manifest" "$1" "$source_ref" "Blender $version (render-kit)" <<'PY'
import json, sys
path, ref, source, tool = sys.argv[1:5]
with open(path, encoding='utf-8') as f:
    text = f.read().strip()
data = json.loads(text) if text else []
if isinstance(data, list):
    rows = data
else:
    rows = data.setdefault(next((k for k in ('assets', 'records', 'items') if k in data), 'assets'), [])
rec = {'ref': ref, 'origin': 'first-party', 'licence-class': 'first-party', 'source': source, 'tool': tool}
at = next((i for i, r in enumerate(rows) if isinstance(r, dict) and r.get('ref') == ref), None)
if at is None:
    rows.append(rec)
else:
    rows[at] = rec
with open(path, 'w', encoding='utf-8') as f:
    json.dump(data, f, indent=2)
    f.write('\n')
PY
}

budget=${RENDER_BUDGET_KB:-150}
count=0 total=0
while IFS= read -r png; do
  webp="$out/$(basename "${png%.png}").webp"
  case $encoder in
    ffmpeg) ffmpeg -nostdin -v error -y -i "$png" -c:v libwebp -quality "$quality" -compression_level 6 -preset picture "$webp" ;;
    cwebp) cwebp -quiet -q "$quality" -alpha_q 100 -m 6 "$png" -o "$webp" </dev/null ;;
  esac
  kb=$(( ($(wc -c < "$webp") + 1023) / 1024 ))
  total=$((total + kb)) count=$((count + 1))
  flag=""; [ "$kb" -le "$budget" ] || flag="  over the ${budget} KB eager budget: lazy-load it, or lower --size or --quality"
  printf '  %s  %s KB (png %s KB)%s\n' "$webp" "$kb" "$(( ($(wc -c < "$png") + 1023) / 1024 ))" "$flag"
  if [ "$record" = 1 ]; then
    case $manifest in *.json|*.JSON) record_json "$(relative "$webp")" ;; *) record_md "$(relative "$webp")" ;; esac
  fi
done < <(awk '!seen[$0]++' "$list")
printf 'render.sh: %s WebP file(s), %s KB in all, via %s%s\n' "$count" "$total" "$encoder" \
  "$([ "$record" = 1 ] && printf ', recorded in %s' "$manifest")"
