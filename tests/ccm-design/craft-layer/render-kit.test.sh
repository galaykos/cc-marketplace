#!/usr/bin/env bash
# render-kit.test.sh — find-blender.sh picks $BLENDER, else the newest ~/Applications/blender-*/blender (4.10 over 4.2), skips one older than 4.2 and exits 1 with one line when none runs; render.sh, through a stand-in Blender and an ffmpeg that reads stdin, converts and records all three PNGs and takes no assets/ folder for the manifest; then it draws examples/hero-dock.py at 64 px into transparent WebP layers whose provenance records divergence.mjs's asset-manifest accepts, once per file across re-runs; and layer-motion.js shifts no layer under the motion kit's data-motion="reduce" or the OS setting, but does under "full".
# Misses: the render half SKIPs without a Blender 4.2+ and a WebP encoder (CI has neither); art quality is never judged; flatpak, snap, /opt and Blender.app are not faked; layer-motion runs on a stub DOM, and its CSS is never run.
# Why, limits, history: rationale/derivations/plugin-craft-layer.md § plugins/craft-layer/scripts/__tests__/render-kit.test.sh
set -u
here=$(cd "$(dirname "$0")" && pwd)
KIT="$here/../../template/render-kit"
DIVERGENCE="$here/../../template/craft-gates/divergence.mjs"
WS=$(mktemp -d)
trap 'rm -rf "$WS"' EXIT
pass=0 fail=0
ok() { pass=$((pass + 1)); printf 'PASS: %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf 'FAIL: %s\n%s\n' "$1" "$(printf '%s\n' "${2:-}" | sed 's/^/      /')"; }
finish() { printf '\nrender-kit: %s passed, %s failed\n' "$pass" "$fail"; [ "$fail" -eq 0 ]; exit; }

fake() { # path version
  mkdir -p "$(dirname "$1")"
  printf '#!/bin/sh\necho "Blender %s"\n' "$2" > "$1"
  chmod +x "$1"
}
mkdir -p "$WS/bin"
for t in bash sh sed head sort; do ln -s "$(command -v "$t")" "$WS/bin/$t"; done
resolve() { # home [BLENDER] -> stdout, then "rc=N", then stderr lines
  local out err rc
  out=$(env -i HOME="$1" PATH="$WS/bin" ${2:+BLENDER="$2"} bash "$KIT/find-blender.sh" 2>"$WS/err"); rc=$?
  printf '%s\nrc=%s\n%s' "$out" "$rc" "$(cat "$WS/err")"
}

for v in 3.6.0 4.2.3 4.10.0; do fake "$WS/h1/Applications/blender-$v-linux-x64/blender" "$v"; done
got=$(resolve "$WS/h1")
want=$(printf '%s\t4.10.0\nrc=0' "$WS/h1/Applications/blender-4.10.0-linux-x64/blender")
[ "$got" = "$want" ] && ok "the newest ~/Applications Blender wins by version, not by name" || bad "newest ~/Applications Blender" "$got"

fake "$WS/custom/blender" 4.5.0
got=$(resolve "$WS/h1" "$WS/custom/blender")
[ "$(printf '%s' "$got" | head -1)" = "$(printf '%s\t4.5.0' "$WS/custom/blender")" ] && ok "\$BLENDER comes before every search path" || bad "\$BLENDER first" "$got"

system=$(compgen -G '/opt/blender*/blender'; ls /snap/bin/blender /Applications/Blender.app/Contents/MacOS/Blender 2>/dev/null)
if [ -n "$system" ]; then
  printf 'SKIP: this machine has a system Blender (%s), so the none-found cases cannot be isolated\n' "$system"
else
  fake "$WS/h2/Applications/blender-3.6.0-linux-x64/blender" 3.6.0
  got=$(resolve "$WS/h2")
  if printf '%s' "$got" | grep -q '^rc=1$' && [ "$(printf '%s\n' "$got" | sed '1,/^rc=/d' | wc -l)" -eq 1 ] \
     && printf '%s' "$got" | grep -q '3\.6\.0' && printf '%s' "$got" | grep -q 'BLENDER='; then
    ok "a Blender older than 4.2 is skipped by name and version, exit 1 on one line"
  else bad "old Blender skipped" "$got"; fi
  mkdir -p "$WS/h3"
  got=$(resolve "$WS/h3")
  if printf '%s' "$got" | grep -q '^rc=1$' && printf '%s' "$got" | grep -q '^find-blender: no Blender 4.2+ found'; then
    ok "no Blender anywhere: exit 1 and one line naming where it looked"
  else bad "no Blender" "$got"; fi
fi

if command -v node >/dev/null 2>&1; then
  cp "$KIT/layer-motion.js" "$WS/layer-motion.mjs"
  got=$(node --input-type=module -e '
const root = { dataset: {}, classList: { contains: () => false } }
const os = { reduce: false }
const feature = { "pointer: fine": () => true, "prefers-reduced-motion: reduce": () => os.reduce, "prefers-reduced-motion: no-preference": () => !os.reduce }
globalThis.document = { documentElement: root }
globalThis.matchMedia = (q) => ({ get matches() { return q.split(/\s+and\s+/).every((c) => feature[c.replace(/[()]/g, "").trim()]()) } })
let queued = []
globalThis.requestAnimationFrame = (fn) => queued.push(fn)
globalThis.cancelAnimationFrame = () => {}
const { parallax } = await import(process.argv[1])
let move, wrote
const stage = { style: { setProperty: () => { wrote = true }, removeProperty() {} }, getBoundingClientRect: () => ({ left: 0, top: 0, width: 100, height: 100 }) }
parallax(stage, { addEventListener: (type, fn) => { if (type === "pointermove") move = fn }, removeEventListener() {} })
const shifts = (reduce, site) => {
  os.reduce = reduce
  if (site) root.dataset.motion = site; else delete root.dataset.motion
  wrote = false
  move({ clientX: 80, clientY: 20 })
  const q = queued; queued = []; q.forEach((fn) => fn())
  return wrote
}
console.log([shifts(false), shifts(false, "reduce"), shifts(true), shifts(true, "full")].join(" "))
' "$WS/layer-motion.mjs" 2>&1)
  [ "$got" = "true false false true" ] && ok "layer-motion.js shifts no layer under the motion kit's data-motion=reduce or the OS setting, and does under full" \
    || bad "layer-motion.js and data-motion" "got '$got', want 'true false false true' (no setting, site reduce, OS reduce, OS reduce + site full)"
else
  printf 'SKIP: node not installed — the layer-motion case did NOT run\n'
fi

# The conversion loop with no Blender: a stand-in renders the PNGs its scene args name; the stand-in ffmpeg reads a byte of stdin unless
# given -nostdin, as ffmpeg 8.0 does once an encode passes about 100 ms (a 2400 px PNG, 2026-12-21), and fails on a missing input.
mkdir -p "$WS/stand"
cat > "$WS/stand/blender" <<'SH'
#!/bin/sh
[ "$1" = --version ] && { echo "Blender 4.5.0"; exit 0; }
while [ "$1" != -- ]; do shift; done; shift
for n; do printf png > "$RENDER_OUT/$n.png"; printf '%s/%s.png\n' "$RENDER_OUT" "$n" >> "$RENDER_LIST"; done
SH
cat > "$WS/stand/ffmpeg" <<'SH'
#!/bin/sh
case " $* " in *" -encoders "*) echo ' V....D libwebp              libwebp WebP image (codec webp)'; exit 0 ;; esac
case " $* " in *" -nostdin "*) ;; *) dd bs=1 count=1 >/dev/null 2>&1 ;; esac
while [ $# -gt 1 ]; do [ "$1" = -i ] && { [ -f "$2" ] || { echo "$2: No such file or directory" >&2; exit 1; }; }; shift; done
printf 'RIFF....WEBP' > "$1"
SH
chmod +x "$WS/stand/blender" "$WS/stand/ffmpeg"
: > "$WS/stand/scene.py"
stand_render() { # project-dir png-names... -> render.sh output, then "rc=N"
  local dir=$1; shift
  (cd "$dir" && PATH="$WS/stand:$PATH" BLENDER="$WS/stand/blender" bash "$KIT/render.sh" "$WS/stand/scene.py" public/art "$@" 2>&1); printf 'rc=%s' "$?"
}
mkdir -p "$WS/s1"
got=$(stand_render "$WS/s1" one two three)
n=$(ls "$WS/s1/public/art" 2>/dev/null | grep -c '\.webp$') r=$(grep -c '^- ref: public/art/[a-z]*\.webp · ' "$WS/s1/ASSETS.md" 2>/dev/null)
[ "${got##*rc=}" = 0 ] && [ "$n" = 3 ] && [ "$r" = 3 ] && ok "three PNGs give three WebPs and three records through an encoder that reads stdin" \
  || bad "three PNGs through an encoder that reads stdin" "$n WebP, ${r:-0} records; $got"
mkdir -p "$WS/s2/assets"
got=$(stand_render "$WS/s2" one)
[ "${got##*rc=}" = 0 ] && grep -q '^- ref: public/art/one\.webp · ' "$WS/s2/ASSETS.md" 2>/dev/null && ok "a root assets/ folder is not taken for the manifest" \
  || bad "a root assets/ folder is not taken for the manifest" "$got"

if ! bash "$KIT/find-blender.sh" >/dev/null 2>&1; then
  printf 'SKIP: no Blender 4.2+ on this machine — the render, WebP and manifest cases did NOT run\n'; finish
fi
if ! { command -v ffmpeg >/dev/null 2>&1 && ffmpeg -hide_banner -encoders 2>/dev/null | grep ' libwebp ' >/dev/null; } && ! command -v cwebp >/dev/null 2>&1; then
  printf 'SKIP: no WebP encoder (ffmpeg with libwebp, or cwebp) — the render, WebP and manifest cases did NOT run\n'; finish
fi

P="$WS/proj"
mkdir -p "$P/src"
printf '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 10 10"><circle cx="5" cy="5" r="4"/></svg>\n' > "$P/mark.svg"
log=$(cd "$P" && bash "$KIT/render.sh" --size 64 --samples 4 "$KIT/examples/hero-dock.py" public/art -- --logo mark.svg --accent '#ff6a00' 2>&1); rc=$?
layers="hero-base hero-subject hero-tile"
problems=""
[ "$rc" -eq 0 ] || problems="render.sh exit $rc"
for f in $layers; do
  w="$P/public/art/$f.webp" p="$P/.cc-artifacts/craft-layer/renders/hero-dock/$f.png"
  [ "$(head -c 12 "$w" 2>/dev/null | tail -c 4)" = WEBP ] || { problems="$problems; $f.webp is not a WebP"; continue; }
  LC_ALL=C grep -q ALPH "$w" || problems="$problems; $f.webp lost its alpha"
  [ "$(od -An -tu1 -j25 -N1 "$p" | tr -d ' ')" = 6 ] || problems="$problems; $f.png is not RGBA"
done
[ "$(od -An -tu1 -j16 -N8 "$P/.cc-artifacts/craft-layer/renders/hero-dock/hero-base.png" 2>/dev/null | tr -s ' ')" = \
  "$(od -An -tu1 -j16 -N8 "$P/.cc-artifacts/craft-layer/renders/hero-dock/hero-subject.png" 2>/dev/null | tr -s ' ')" ] \
  || problems="$problems; the base and subject layers differ in size"
[ -z "$problems" ] && ok "a 64 px render gives transparent WebP layers of one size (RGBA PNG masters kept)" || bad "64 px render" "$problems
$log"

(cd "$P" && bash "$KIT/render.sh" --size 32 --samples 1 "$KIT/examples/hero-dock.py" public/art >/dev/null 2>&1)
dupes=$(grep -c -- '- ref: public/art/hero-base.webp · ' "$P/ASSETS.md" 2>/dev/null)
[ "$dupes" = 1 ] && ok "a re-render replaces its manifest record instead of adding a second" || bad "one record per file" "$(cat "$P/ASSETS.md" 2>/dev/null)"

if command -v node >/dev/null 2>&1; then
  printf ':root { --primary: oklch(0.55 0.15 250); }\n' > "$P/src/index.css"
  printf '<!doctype html><html lang="en"><body><main><h1>Dock</h1>%s</main></body></html>\n' \
    '<img src="/art/hero-base.webp" alt=""><img src="/art/hero-subject.webp" alt=""><img src="/art/hero-tile.webp" alt="">' > "$P/index.html"
  for f in $layers; do head -c 110000 /dev/zero >> "$P/public/art/$f.webp"; done
  state() { (cd "$P" && node "$DIVERGENCE" 2>&1) | awk '$2 == "asset-manifest" { print $1; exit }'; }
  with=$(state)
  mv "$P/ASSETS.md" "$WS/ASSETS.md"
  without=$(state)
  if [ "$with" = PASS ] && [ "$without" = FAIL ]; then
    ok "divergence.mjs's asset-manifest passes the records render.sh wrote, and fails the same heavy files with none"
  else bad "asset-manifest reads render.sh's records" "with the manifest: '$with', without: '$without'"; fi
else
  printf 'SKIP: node not installed — the asset-manifest case did NOT run\n'
fi
finish
