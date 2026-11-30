#!/usr/bin/env bash
# Drives board-export.sh, whose --png and --pdf go through page-export.py: no browser exits 3 with the install hint; --help and the missing-board error print their recorded text; --which prints the browser; a page without meta tags exits 2; a stand-in browser's launch (no --no-sandbox but as root or with DESIGN_KIT_BROWSER_NO_SANDBOX=1, --user-data-dir, every NO_NETWORK flag, about:blank, no file:) and its failure, which keeps an earlier PDF and leaves no folder or server; the whole harness, run with no browser under DESIGN_KIT_REQUIRE_BROWSER=1, fails; with a real browser artboard 2 alone as a 375 x 812 PNG and the board as 2 pages of 612 x 792 pt (0.21.0's, measured 2026-11-30, Google Chrome 158.0.8127.36), a board outside the folder from a throwaway copy that is gone after, an artboard whose file:// frame and fetch to another loopback port reach nothing (0.21.0's capture of it showed the frame, 120000 of 120000 pixels magenta, and reached the listener, 1 connection: run once on 2026-11-30, Google Chrome 158.0.8127.36), and a run failing at artboard 2 that keeps artboard 1 and an earlier artboard-2 file; 127.0.0.1:8123 as it was.
# Misses: a PNG's look beyond the probe's colour; browsers other than Chromium; a frame drawn in another colour.
# Why, limits, history: rationale/derivations/plugin-design-kit.md § plugins/design-kit/scripts/__tests__/board-export.test.sh
set -euo pipefail
self="$(cd "$(dirname "$0")" && pwd)/$(basename "$0")"
unset CLAUDE_PROJECT_DIR DESIGN_KIT_DIR DESIGN_KIT_OPEN DESIGN_KIT_OPENER DESIGN_KIT_BROWSER_NO_SANDBOX
here="$(cd "$(dirname "$0")/.." && pwd)"
tmp="$(mktemp -d)"; tt="$(cd "$tmp" && pwd -P)/tt"; mkdir "$tt" "$tmp/cache" "$tmp/nohome"; lp=""
free_port() { python3 -I -c 'import socket; s = socket.socket(); s.bind(("127.0.0.1", 0)); print(s.getsockname()[1]); s.close()'; }
export XDG_CACHE_HOME="$tmp/cache" DESIGN_KIT_PORT="$(free_port)" FAKE_LOG="$tmp/fake.log"
trap 'cd /; [ -z "$lp" ] || kill "$lp" 2>/dev/null || true; pkill -f "serve.py --docroot $tt/" || true; rm -rf "$tmp"' EXIT
cd "$tmp"

fail() { echo "FAIL: $1"; exit 1; }
ok() { echo "ok: $1"; }
run() { set +e; "$@" >"$tmp/out" 2>"$tmp/err"; rc=$?; set -e; }
said() { cat "$tmp/err"; }
bx() { TMPDIR="$tt" bash "$here/board-export.sh" "$@"; }
left() { [ -z "$(ls -A "$tt")" ] && ! pgrep -f "serve.py --docroot $tt/" >/dev/null; }
port8123() { python3 -I -c 'import socket; s = socket.socket(); s.settimeout(1); print("up" if s.connect_ex(("127.0.0.1", 8123)) == 0 else "down"); s.close()'; }
was8123="$(port8123)"
# pdfis <file> <pages> <w> <h>: that many pages, every MediaBox within 1 pt of w x h
pdfis() { python3 -I - "$@" <<'PY'
import re, sys
d = open(sys.argv[1], "rb").read()
want, w, h = (int(x) for x in sys.argv[2:5])
n = len(re.findall(rb"/Type\s*/Page(?![a-zA-Z])", d))
boxes = [tuple(float(x) for x in b) for b in re.findall(rb"/MediaBox\s*\[\s*([-0-9.]+)\s+([-0-9.]+)\s+([-0-9.]+)\s+([-0-9.]+)\s*\]", d)]
print(n, "pages", *("%gx%g" % (b[2] - b[0], b[3] - b[1]) for b in boxes))
sys.exit(0 if n == want and n and boxes and all(abs(b[2] - b[0] - w) <= 1 and abs(b[3] - b[1] - h) <= 1 for b in boxes) else 1)
PY
}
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

# what --help prints, recorded here byte for byte
cat > usage.want <<'EOF'
# board-export.sh — export a design board's artboards to PNG (one per artboard) or PDF.
#
# WHAT IT DOES. `board-export.sh <board.html> --png [--board N]` opens the
# board's static content URL with `#board=N` in a headless Chromium-family
# browser that keeps its sandbox (off as root or with
# DESIGN_KIT_BROWSER_NO_SANDBOX=1) and has no network, at that artboard's own
# frame size (read from the page's `<meta name="design-kit-board" content="N:WxH">`
# tags; the shell isolates one artboard when the hash is set) and writes
# `<board>-board-N.png` beside the file — every artboard unless --board names one.
# `--pdf` prints the whole board through the shell's print CSS, one artboard per
# page, to `<board>.pdf`. `--which` prints the browser it would use and exits.
#
# BROWSER RESOLUTION, first hit wins: $DESIGN_KIT_BROWSER; google-chrome, chromium,
# chromium-browser, microsoft-edge, chrome on PATH; the macOS app bundles for
# Chrome, Chromium, Edge; a Playwright-installed Chromium under ~/Library/Caches or
# ~/.cache/ms-playwright. None found → the exact install hint, exit 3.
#
# WHAT IT DOES NOT DO. No Safari or Firefox (the export drives Chrome's
# DevTools; not wired). No scaling: PNGs are 1× at frame size. Standing:
# scripts/__tests__/board-export.test.sh drives the no-browser exit, the
# launch's sandbox and no-network flags and, when a browser is present on the
# machine running it, real PNGs and a PDF.
EOF
cat > fake <<'EOF'
#!/bin/sh
: > "$FAKE_LOG"
for a in "$@"; do printf '%s\n' "$a" >> "$FAKE_LOG"; done
echo "No usable sandbox!" >&2
exit 1
EOF
chmod +x fake; fake="$tmp/fake"
run bash "$here/board-export.sh" --help
[ "$rc" = 0 ] && cmp -s "$tmp/out" usage.want || fail "--help prints its recorded text: rc=$rc $(diff usage.want "$tmp/out" | head -n 6)"
{ echo "board-export: board.html path required"; cat usage.want; } > missing.want
run env DESIGN_KIT_BROWSER="$fake" bash "$here/board-export.sh" --png
[ "$rc" = 2 ] && [ ! -s "$tmp/out" ] && cmp -s "$tmp/err" missing.want || fail "the missing-board error prints its recorded text: rc=$rc $(diff missing.want "$tmp/err" | head -n 6)"
ok "--help and the missing-board error print their recorded text"

run env DESIGN_KIT_BROWSER="$fake" bash "$here/board-export.sh" --which
[ "$rc" = 0 ] && [ "$(cat "$tmp/out")" = "$fake" ] || fail "--which prints the browser it would use: rc=$rc $(cat "$tmp/out") $(said)"
ok "--which prints the browser it would use"
printf '<html><body>no meta</body></html>' > plain.html
run env DESIGN_KIT_BROWSER="$fake" bash "$here/board-export.sh" plain.html --png
[ "$rc" = 2 ] || fail "a page without meta tags exits 2: rc=$rc $(said)"
ok "a page without meta tags exits 2"

nonet=("--proxy-server=http://127.0.0.1:9" "--host-resolver-rules=MAP * ~NOTFOUND, EXCLUDE 127.0.0.1"
       "--webrtc-ip-handling-policy=disable_non_proxied_udp" "--force-webrtc-ip-handling-policy=disable_non_proxied_udp")
launched() {
  grep -q '^--user-data-dir=' "$FAKE_LOG" && grep -qx -- --remote-debugging-pipe "$FAKE_LOG" && [ "$(tail -n 1 "$FAKE_LOG")" = about:blank ] || return 1
  local f; for f in "${nonet[@]}"; do grep -qxF -- "$f" "$FAKE_LOG" || return 1; done
  ! grep -qE 'file:|--screenshot|--print-to-pdf' "$FAKE_LOG"
}
printf 'OLD' > board.pdf
run env DESIGN_KIT_BROWSER="$fake" TMPDIR="$tt" bash "$here/board-export.sh" board.html --pdf
if [ "$(id -u)" = 0 ]; then grep -qx -- --no-sandbox "$FAKE_LOG" || fail "the launch: as root it lacks --no-sandbox"
else ! grep -qx -- --no-sandbox "$FAKE_LOG" || fail "the launch: --no-sandbox without root or DESIGN_KIT_BROWSER_NO_SANDBOX=1"; fi
[ "$rc" = 4 ] && launched || fail "the launch keeps the sandbox, a throwaway profile and no network: rc=$rc, arguments: $(cat "$FAKE_LOG" 2>/dev/null)"
ok "the launch keeps the sandbox, a throwaway profile and no network"
[ "$(cat board.pdf)" = OLD ] && left || fail "a failed export keeps the earlier PDF and leaves no folder or server: board.pdf $(head -c 20 board.pdf), $(ls -A "$tt")"
ok "a failed export keeps the earlier PDF and leaves no folder or server"
off_why="DESIGN_KIT_BROWSER_NO_SANDBOX=1"; [ "$(id -u)" != 0 ] || off_why="running as root"
run env DESIGN_KIT_BROWSER_NO_SANDBOX=1 DESIGN_KIT_BROWSER="$fake" TMPDIR="$tt" bash "$here/board-export.sh" board.html --pdf
[ "$rc" = 4 ] && grep -qx -- --no-sandbox "$FAKE_LOG" && grep -qF "the browser's sandbox is off ($off_why)" "$tmp/err" && left \
  || fail "DESIGN_KIT_BROWSER_NO_SANDBOX=1 turns the sandbox off and says so: rc=$rc $(said)"
ok "DESIGN_KIT_BROWSER_NO_SANDBOX=1 turns the sandbox off and says so"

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

  printf '<!doctype html><body style="margin:0;background:#ff00ff"></body>' > magenta.html
  python3 -I - "$tmp/port" "$tmp/count" <<'PY' &
import os, socket, sys, time
s = socket.socket(); s.bind(("127.0.0.1", 0)); s.listen(16); s.settimeout(0.2)
def put(path, text):
    with open(path + ".w", "w") as fh:
        fh.write(text)
    os.replace(path + ".w", path)
put(sys.argv[2], "0")
put(sys.argv[1], str(s.getsockname()[1]))
n, end = 0, time.monotonic() + 90
while time.monotonic() < end:
    try:
        c, _ = s.accept(); c.close(); n += 1; put(sys.argv[2], str(n))
    except socket.timeout:
        pass
PY
  lp=$!
  for _ in $(seq 50); do [ -s "$tmp/port" ] && break; sleep 0.1; done
  [ -s "$tmp/port" ] || fail "the listener did not start"
  printf '<!doctype html><html><head><meta charset="utf-8"><meta name="design-kit-board" content="1:400x300"><style>body{margin:0;background:#fff}iframe{border:0;width:400px;height:300px;display:block}</style></head><body><iframe src="file://%s/magenta.html"></iframe><script>fetch("http://127.0.0.1:%s/x").catch(function(){})</script></body></html>' "$tmp" "$(cat "$tmp/port")" > probe.html
  run bx probe.html --png
  sleep 1
  kill -0 "$lp" 2>/dev/null || fail "the listener stopped before the probe's export ended, so its count proves nothing"
  [ "$rc" = 0 ] && [ "$(magenta probe-board-1.png 2>/dev/null)" = 0 ] && [ "$(cat "$tmp/count")" = 0 ] \
    || fail "an artboard's file:// frame and its fetch to another loopback port reach nothing: rc=$rc, $(magenta probe-board-1.png 2>&1 | tail -n 1) magenta pixels, $(cat "$tmp/count") connections: $(said)"
  ok "an artboard's file:// frame and its fetch to another loopback port reach nothing"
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

[ "$(port8123)" = "$was8123" ] || fail "127.0.0.1:8123 was $was8123 before the harness and is $(port8123) after"
ok "127.0.0.1:8123 as it was before"
echo "PASS board-export.test.sh"
