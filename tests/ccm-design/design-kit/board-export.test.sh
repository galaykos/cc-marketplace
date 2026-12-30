#!/usr/bin/env bash
# Drives board-export.sh, whose --png and --pdf go through page-export.py: no browser exits 3 with the install hint; --help and the missing-board error print the synopsis and the exit-3 sentence; --which prints the browser; a page without meta tags exits 2; a stand-in browser launched as page-export.py launches one (the DevTools pipe, no file:) and its failure, which keeps an earlier PDF and leaves no folder or server; the whole harness, run with no browser under DESIGN_KIT_REQUIRE_BROWSER=1, fails; with a real browser artboard 2 alone as a 375 x 812 PNG and the board as 2 pages of 612 x 792 pt (0.21.0's, measured 2026-11-30, Google Chrome 158.0.8127.36), a board outside the folder from a throwaway copy that is gone after, a board in the project's folder found by dk.sh's rule with no DESIGN_KIT_DIR (CLAUDE_PROJECT_DIR, no git), an artboard whose 50 x 40 magenta block shows as exactly 2000 pixels while its file:// frame and fetch to another loopback port reach nothing (0.21.0's capture of that probe before the block was added showed the frame, 120000 of 120000 pixels magenta, and reached the listener, 1 connection: run once on 2026-11-30, Google Chrome 158.0.8127.36), and a run failing at artboard 2 that keeps artboard 1 and an earlier artboard-2 file; no process it started on 127.0.0.1:8123.
# Misses: a PNG's look beyond the probe's colour; browsers other than Chromium; a frame drawn in another colour.
# Why, limits, history: rationale/derivations/plugin-design-kit.md § plugins/design-kit/scripts/__tests__/board-export.test.sh
set -euo pipefail
self="$(cd "$(dirname "$0")" && pwd)/$(basename "$0")"
unset CLAUDE_PROJECT_DIR DESIGN_KIT_DIR DESIGN_KIT_OPEN DESIGN_KIT_OPENER DESIGN_KIT_BROWSER_NO_SANDBOX
here="$(cd "$(dirname "$0")/.." && pwd)"
tmp="$(mktemp -d)"; tmpp="$(cd "$tmp" && pwd -P)"; tt="$tmpp/tt"; mkdir "$tt" "$tmp/cache" "$tmp/nohome"; lp=""
free_port() { python3 -I -c 'import socket; s = socket.socket(); s.bind(("127.0.0.1", 0)); print(s.getsockname()[1]); s.close()'; }
export XDG_CACHE_HOME="$tmp/cache" DESIGN_KIT_PORT="$(free_port)" FAKE_LOG="$tmp/fake.log"
trap 'cd /; [ -z "$lp" ] || kill "$lp" 2>/dev/null || true; pkill -f "serve.py --docroot $tmpp/" || true; rm -rf "$tmp"' EXIT
cd "$tmp"
. "$here/__tests__/export-lib.sh"

fail() { echo "FAIL: $1"; exit 1; }
ok() { echo "ok: $1"; }
run() { set +e; "$@" >"$tmp/out" 2>"$tmp/err"; rc=$?; set -e; }
said() { cat "$tmp/err"; }
bx() { TMPDIR="$tt" bash "$here/board-export.sh" "$@"; }
pngsize() { python3 -I -c 'import struct, sys; d = open(sys.argv[1], "rb").read(24); print("%dx%d" % struct.unpack(">II", d[16:24]))' "$1" 2>/dev/null || true; }
# magenta <png>: how many pixels are ff00ff, decoded as dk.test.sh's px() decodes Chrome's PNGs (8-bit RGB or RGBA, not interlaced)
magenta() { python3 -I - "$1" <<'PY'
import struct, sys, zlib
with open(sys.argv[1], "rb") as fh: data = fh.read()
at, packed = 8, b""
while at < len(data):
    n, kind = struct.unpack(">I4s", data[at:at + 8]); body = data[at + 8:at + 8 + n]; at += 12 + n
    if kind == b"IHDR": w, h, depth, colour, _, _, laced = struct.unpack(">IIBBBBB", body)
    if kind == b"IDAT": packed += body
assert data[:8] == b"\x89PNG\r\n\x1a\n" and (depth, laced) == (8, 0), "not a PNG this can read"
bpp = {2: 3, 6: 4}[colour]; line = w * bpp; flat = zlib.decompress(packed); up, hits = bytes(line), 0
for y in range(h):
    how, row = flat[y * (line + 1)], bytearray(flat[y * (line + 1) + 1:(y + 1) * (line + 1)])
    for i in range(line):
        a, b, c = (row[i - bpp], up[i], up[i - bpp]) if i >= bpp else (0, up[i], 0)
        paeth = min((abs(b - c), 0, a), (abs(a - c), 1, b), (abs(a + b - 2 * c), 2, c))[2]
        row[i] = (row[i] + (0, a, b, (a + b) // 2, paeth)[how]) & 255
    hits += sum(1 for x in range(w) if row[x * bpp:x * bpp + 3] == b"\xff\x00\xff")
    up = row
print(hits)
PY
}

cat > spec.json <<'JSON'
{"title":"Export probe","boards":[
 {"title":"A","tradeoff":"a","device":"phone","body":"<div class=\"dk-pad\"><h1>Artboard A</h1><p>Visible in the PNG.</p></div>"},
 {"title":"B","tradeoff":"b","device":"phone","body":"<div class=\"dk-pad\"><h1>Artboard B</h1></div>"}]}
JSON
python3 "$here/board-build.py" spec.json --out board.html >/dev/null 2>&1

run env DESIGN_KIT_BROWSER=/nonexistent bash "$here/board-export.sh" x.html --png
[ "$rc" = 3 ] && grep -qi "install" "$tmp/err" && grep -q "DESIGN_KIT_BROWSER" "$tmp/err" || fail "no browser exits 3 with the install hint: rc=$rc $(said)"
ok "no browser exits 3 with the install hint"

stand_in fake; fake="$tmp/fake"
synopsis="board-export.sh <board.html> --png [--board N] | --pdf | --which"
exit3="3 no browser (the exact install hint) or no python3"
run bash "$here/board-export.sh" --help
[ "$rc" = 0 ] && grep -qF -- "$synopsis" "$tmp/out" && grep -qF -- "$exit3" "$tmp/out" || fail "--help prints the synopsis and the exit-3 sentence: rc=$rc $(cat "$tmp/out")"
run env DESIGN_KIT_BROWSER="$fake" bash "$here/board-export.sh" --png
[ "$rc" = 2 ] && [ ! -s "$tmp/out" ] && [ "$(head -n 1 "$tmp/err")" = "board-export: board.html path required" ] && grep -qF -- "$synopsis" "$tmp/err" \
  || fail "the missing-board error names the board and prints the synopsis: rc=$rc $(said)"
ok "--help and the missing-board error print the synopsis and the exit-3 sentence"

run env DESIGN_KIT_BROWSER="$fake" bash "$here/board-export.sh" --which
[ "$rc" = 0 ] && [ "$(cat "$tmp/out")" = "$fake" ] || fail "--which prints the browser it would use: rc=$rc $(cat "$tmp/out") $(said)"
ok "--which prints the browser it would use"
printf '<html><body>no meta</body></html>' > plain.html
run env DESIGN_KIT_BROWSER="$fake" bash "$here/board-export.sh" plain.html --png
[ "$rc" = 2 ] || fail "a page without meta tags exits 2: rc=$rc $(said)"
ok "a page without meta tags exits 2"

printf 'OLD' > board.pdf
run env DESIGN_KIT_BROWSER="$fake" TMPDIR="$tt" bash "$here/board-export.sh" board.html --pdf
[ "$rc" = 4 ] && launched || fail "the launch goes through page-export.py: rc=$rc, arguments: $(cat "$FAKE_LOG" 2>/dev/null)"
ok "the launch goes through page-export.py"
[ "$(cat board.pdf)" = OLD ] && left || fail "a failed export keeps the earlier PDF and leaves no folder or server: board.pdf $(head -c 20 board.pdf), $(ls -A "$tt")"
ok "a failed export keeps the earlier PDF and leaves no folder or server"

if [ -z "${DESIGN_KIT_TEST_INNER:-}" ]; then
  # the override returns before any search (board-export.sh's find_browser), so PATH stays whole
  run env DESIGN_KIT_TEST_INNER=1 DESIGN_KIT_REQUIRE_BROWSER=1 DESIGN_KIT_BROWSER=/nonexistent HOME="$tmp/nohome" bash "$self"
  [ "$rc" = 1 ] && grep -qxF "FAIL: no Chromium-family browser found and DESIGN_KIT_REQUIRE_BROWSER=1" "$tmp/out" \
    || fail "with no browser and DESIGN_KIT_REQUIRE_BROWSER=1 the harness fails: rc=$rc $(tail -n 3 "$tmp/out")"
  ok "with no browser and DESIGN_KIT_REQUIRE_BROWSER=1 the harness fails"
fi

if ! browser="$(bash "$here/board-export.sh" --which 2>/dev/null)"; then
  [ "${DESIGN_KIT_REQUIRE_BROWSER:-}" != 1 ] || fail "no Chromium-family browser found and DESIGN_KIT_REQUIRE_BROWSER=1"
  echo "SKIP: no Chromium-family browser; the real PNG and PDF cases did not run"
else
  run bx board.html --png --board 2
  [ "$rc" = 0 ] && [ "$(wc -l < "$tmp/out" | tr -d ' ')" = 1 ] && case "$(cat "$tmp/out")" in *board-2.png) true ;; *) false ;; esac \
    && [ "$(pngsize board-board-2.png)" = 375x812 ] && [ ! -e board-board-1.png ] \
    || fail "artboard 2 alone is a 375 x 812 PNG, as 0.21.0's was: rc=$rc, printed $(cat "$tmp/out"), $(pngsize board-board-2.png): $(said)"
  ok "artboard 2 alone is a 375 x 812 PNG, as 0.21.0's was"
  grep -q "exported from a throwaway copy, without the files beside it" "$tmp/err" && left \
    || fail "a board outside the folder exports from a throwaway copy that is gone after: $(said) $(ls -A "$tt")"
  ok "a board outside the folder exports from a throwaway copy that is gone after"
  run bx board.html --pdf
  [ "$rc" = 0 ] && pdfis board.pdf 2 612 792 >/dev/null || fail "the board prints 2 pages of 612 x 792 pt, as 0.21.0 did: rc=$rc, $(pdfis board.pdf 2 612 792 || true): $(said)"
  ok "the board prints 2 pages of 612 x 792 pt, as 0.21.0 did"
  mkdir -p proj/sub proj/.cc-artifacts/design-kit/boards; cp board.html proj/.cc-artifacts/design-kit/boards/b.html
  set +e; (cd proj/sub && CLAUDE_PROJECT_DIR="$tmp/proj" TMPDIR="$tt" bash "$here/board-export.sh" ../.cc-artifacts/design-kit/boards/b.html --pdf >"$tmp/out" 2>"$tmp/err"); rc=$?; set -e
  [ "$rc" = 0 ] && [ "$(head -c 4 proj/.cc-artifacts/design-kit/boards/b.pdf)" = "%PDF" ] && ! grep -q throwaway "$tmp/err" && left \
    || fail "a board in the project's folder, run from a subfolder with no DESIGN_KIT_DIR, exports through that folder's server: rc=$rc $(said)"
  ok "with no DESIGN_KIT_DIR a board in the project's folder exports through that folder, found by dk.sh's rule"

  printf '<!doctype html><body style="margin:0;background:#ff00ff"></body>' > magenta.html
  listen "$tmp/port" "$tmp/count"
  printf '<!doctype html><html><head><meta charset="utf-8"><meta name="design-kit-board" content="1:450x300"><style>body{margin:0;background:#fff;display:flex;align-items:flex-start}iframe{border:0;width:400px;height:300px;display:block}div{width:50px;height:40px;background:#ff00ff}</style></head><body><iframe src="file://%s/magenta.html"></iframe><div></div><script>fetch("http://127.0.0.1:%s/x").catch(function(){})</script></body></html>' "$tmp" "$(cat "$tmp/port")" > probe.html
  run bx probe.html --png
  sleep 1
  kill -0 "$lp" 2>/dev/null || fail "the listener stopped before the probe's export ended, so its count proves nothing"
  [ "$rc" = 0 ] && [ "$(magenta probe-board-1.png 2>/dev/null)" = 2000 ] && [ "$(cat "$tmp/count")" = 0 ] \
    || fail "an artboard's 50 x 40 block shows as 2000 magenta pixels while its file:// frame and its fetch to another loopback port reach nothing: rc=$rc, $(magenta probe-board-1.png 2>&1 | tail -n 1) magenta pixels, $(cat "$tmp/count") connections: $(said)"
  ok "an artboard's 50 x 40 block shows as 2000 magenta pixels while its file:// frame and its fetch to another loopback port reach nothing"
  kill "$lp" 2>/dev/null || true; lp=""

  printf '<!doctype html><html><head><meta charset="utf-8"><meta name="design-kit-board" content="1:400x300"><meta name="design-kit-board" content="2:400x300"><style>body{margin:0;background:#fff}</style></head><body><script>if (location.hash === "#board=2") location.href = "http://127.0.0.1:%s/";</script></body></html>' "$(free_port)" > two.html
  printf 'OLD' > two-board-2.png
  run bx two.html --png
  [ "$rc" = 4 ] && [ "$(wc -l < "$tmp/out" | tr -d ' ')" = 1 ] && case "$(cat "$tmp/out")" in *two-board-1.png) true ;; *) false ;; esac \
    && [ "$(pngsize two-board-1.png)" = 400x300 ] && [ "$(cat two-board-2.png)" = OLD ] \
    && grep -qF "the page navigated away from itself; nothing was exported" "$tmp/err" && left \
    || fail "a run failing at artboard 2 keeps artboard 1 and the earlier artboard 2 file: rc=$rc, printed $(cat "$tmp/out"), two-board-1.png $(pngsize two-board-1.png), two-board-2.png $(head -c 8 two-board-2.png): $(said)"
  ok "a run failing at artboard 2 keeps artboard 1 and the earlier artboard 2 file"
fi

[ -z "$(port8123)" ] || fail "a process this harness started listens on 127.0.0.1:8123: $(port8123)"
ok "no process this harness started listens on 127.0.0.1:8123"
echo "PASS board-export.test.sh"
