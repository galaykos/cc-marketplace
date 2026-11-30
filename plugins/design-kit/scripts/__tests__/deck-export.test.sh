#!/usr/bin/env bash
# Drives deck-export.sh, whose --pdf goes through page-export.py: no mode exits 2 with 0.21.0's usage line and --help prints the synopsis and the exit-3 sentence; no browser exits 3 with the install hint; a stand-in browser launched as page-export.py launches one (the DevTools pipe, no file:) and its failure, which keeps an earlier PDF and leaves no folder or server; the whole harness, run with no browser under DESIGN_KIT_REQUIRE_BROWSER=1, fails; with a real browser the fixture's 3 pages of 960 x 540 pt (0.21.0's print, measured 2026-11-30, Google Chrome 158.0.8127.36), a deck outside the folder from a throwaway copy that is gone after, a deck in the project's folder found by dk.sh's rule with no DESIGN_KIT_DIR (CLAUDE_PROJECT_DIR, no git), and a probe deck whose magenta block prints as it does alone while its file:// frame and fetch to another loopback port reach nothing (0.21.0's print of it drew the frame, 4 magenta fills where the block alone gives 2, and reached the listener, 1 connection: run once on 2026-11-30, Google Chrome 158.0.8127.36); --pptx consent; no process it started on 127.0.0.1:8123.
# Misses: the PDF's look; the pptxgenjs install unless DESIGN_KIT_TEST_NETWORK=1; browsers other than Chromium; a frame drawn in a colour other than the probe's.
# Why, limits, history: rationale/derivations/plugin-design-kit.md § plugins/design-kit/scripts/__tests__/deck-export.test.sh
set -euo pipefail
self="$(cd "$(dirname "$0")" && pwd)/$(basename "$0")"
unset CLAUDE_PROJECT_DIR DESIGN_KIT_DIR DESIGN_KIT_OPEN DESIGN_KIT_OPENER DESIGN_KIT_BROWSER_NO_SANDBOX
here="$(cd "$(dirname "$0")/.." && pwd)"
tmp="$(mktemp -d)"; tmpp="$(cd "$tmp" && pwd -P)"; tt="$tmpp/tt"; mkdir "$tt" "$tmp/cache" "$tmp/nohome"; lp=""
free_port() { python3 -I -c 'import socket; s = socket.socket(); s.bind(("127.0.0.1", 0)); print(s.getsockname()[1]); s.close()'; }
export XDG_CACHE_HOME="$tmp/cache" DESIGN_KIT_PORT="$(free_port)"
trap 'cd /; [ -z "$lp" ] || kill "$lp" 2>/dev/null || true; pkill -f "serve.py --docroot $tmpp/" || true; rm -rf "$tmp"' EXIT
cd "$tmp"
. "$here/__tests__/export-lib.sh"

fail() { echo "FAIL: $1"; exit 1; }
ok() { echo "ok: $1"; }
# fills FILE: magenta (1 0 1) fill and stroke operators in the content streams zlib inflates
fills() { python3 -I -c 'import re, sys, zlib
d = open(sys.argv[1], "rb").read()
n = 0
for m in re.finditer(rb"stream\r?\n(.*?)\r?\nendstream", d, re.S):
    try:
        body = zlib.decompressobj().decompress(m.group(1))
    except zlib.error:
        continue
    n += len(re.findall(rb"(?<![0-9.])1 0 1 (rg|RG|sc|scn)\b", body))
print(n)' "$1"; }

printf '# T\n## One\n- a\n> notes: n\n## Two\n=> 42 | answer\n' > o.md
python3 "$here/deck-build.py" o.md --out deck.html >/dev/null

set +e; bash "$here/deck-export.sh" deck.html 2>err.txt; rc=$?; set -e
[ "$rc" = 2 ] && [ "$(cat err.txt)" = "usage: deck-export.sh <deck.html> --pdf|--pptx [--out <file>]" ] || fail "no mode should exit 2 with 0.21.0's usage line (rc=$rc): $(cat err.txt)"
ok "no mode exits 2"
help="$(bash "$here/deck-export.sh" --help)"
grep -qF "deck-export.sh <deck.html> --pdf|--pptx [--out <file>]" <<<"$help" && grep -qF "3 a tool is missing (stderr says exactly what to install or which consent is needed)" <<<"$help" \
  || fail "--help should print the synopsis and the exit-3 sentence: $help"
ok "--help prints the synopsis and the exit-3 sentence"

set +e; DESIGN_KIT_BROWSER=/nonexistent bash "$here/deck-export.sh" deck.html --pdf 2>err.txt; rc=$?; set -e
[ "$rc" = 3 ] && grep -q "Install one of" err.txt || fail "missing browser should exit 3 with install hint (rc=$rc): $(cat err.txt)"
ok "no browser exits 3 with the install hint"

stand_in fake
export FAKE_LOG="$tmp/fake.log"
printf 'OLD\n' > out.pdf
set +e; TMPDIR="$tt" DESIGN_KIT_BROWSER="$tmp/fake" bash "$here/deck-export.sh" deck.html --pdf --out out.pdf >/dev/null 2>err.txt; rc=$?; set -e
[ "$rc" = 4 ] && launched || fail "a stand-in browser should be launched as page-export.py launches one and end the export with exit 4 (rc=$rc): $(cat err.txt); arguments: $(cat "$FAKE_LOG" 2>/dev/null)"
ok "the launch goes through page-export.py"
[ "$(cat out.pdf)" = OLD ] && left || fail "a failed export should keep the earlier PDF and leave no folder or server: out.pdf starts $(head -c 20 out.pdf), $tt holds $(ls -A "$tt")"
ok "a failed export keeps the earlier PDF and leaves no folder or server"

if [ -z "${DESIGN_KIT_TEST_INNER:-}" ]; then
  set +e; DESIGN_KIT_TEST_INNER=1 DESIGN_KIT_REQUIRE_BROWSER=1 DESIGN_KIT_BROWSER=/nonexistent HOME="$tmp/nohome" bash "$self" >inner.txt 2>&1; rc=$?; set -e
  [ "$rc" = 1 ] && grep -qxF "FAIL: no Chromium-family browser found and DESIGN_KIT_REQUIRE_BROWSER=1" inner.txt || fail "the harness with no browser under DESIGN_KIT_REQUIRE_BROWSER=1 should exit 1 (rc=$rc): $(cat inner.txt)"
  ok "with no browser and DESIGN_KIT_REQUIRE_BROWSER=1 the harness fails"
fi

set +e; TMPDIR="$tt" bash "$here/deck-export.sh" deck.html --pdf --out out.pdf >/dev/null 2>err.txt; rc=$?; set -e
if [ "$rc" = 3 ]; then
  [ "${DESIGN_KIT_REQUIRE_BROWSER:-0}" != 1 ] || fail "no Chromium-family browser found and DESIGN_KIT_REQUIRE_BROWSER=1"
  echo "SKIP: no Chromium-family browser; the real PDF cases did not run"
else
  [ "$rc" = 0 ] || fail "the deck's PDF export exited $rc: $(cat err.txt)"
  pdfis out.pdf 3 960 540 >pdf.txt || fail "the deck should print 3 pages of 960 x 540 pt, as 0.21.0 did: $(cat pdf.txt)"
  ok "the deck prints 3 pages of 960 x 540 pt, as 0.21.0 did"
  grep -qF "exported from a throwaway copy, without the files beside it" err.txt && left || fail "a deck outside the folder should export from a throwaway copy that is gone after: $(cat err.txt); $tt holds $(ls -A "$tt")"
  ok "a deck outside the folder exports from a throwaway copy that is gone after"
  mkdir -p proj/sub proj/.cc-artifacts/design-kit/decks; cp deck.html proj/.cc-artifacts/design-kit/decks/p.html
  set +e; (cd proj/sub && CLAUDE_PROJECT_DIR="$tmp/proj" TMPDIR="$tt" bash "$here/deck-export.sh" ../.cc-artifacts/design-kit/decks/p.html --pdf --out "$tmp/p.pdf" >/dev/null 2>"$tmp/err.txt"); rc=$?; set -e
  [ "$rc" = 0 ] && [ "$(head -c 4 p.pdf)" = "%PDF" ] && ! grep -q throwaway err.txt && left \
    || fail "a deck in the project's folder, run from a subfolder with no DESIGN_KIT_DIR, should export through that folder's server (rc=$rc): $(cat err.txt)"
  ok "with no DESIGN_KIT_DIR a deck in the project's folder exports through that folder, found by dk.sh's rule"
  printf '<!doctype html><body style="margin:0;background:#ff00ff"></body>' > magenta.html
  listen "$tmp/port" "$tmp/count"
  python3 -I -c 'import sys
d = open(sys.argv[1], encoding="utf-8").read()
i, j = d.index("</section>"), d.rindex("</section>")
block = "<div style=\"width:200px;height:100px;background:#ff00ff\"></div>"
probe = "<iframe src=\"file://%s\" style=\"border:0;width:400px;height:300px\"></iframe><script>fetch(\"http://127.0.0.1:%s/x\").catch(function(){})</script>" % (sys.argv[4], sys.argv[5])
open(sys.argv[2], "w", encoding="utf-8").write(d[:j] + block + d[j:])
open(sys.argv[3], "w", encoding="utf-8").write(d[:i] + probe + d[i:j] + block + d[j:])' deck.html block.html probe.html "$tmp/magenta.html" "$(cat "$tmp/port")"
  set +e; TMPDIR="$tt" bash "$here/deck-export.sh" block.html --pdf --out block.pdf >/dev/null 2>err.txt; rc=$?; set -e
  [ "$rc" = 0 ] || fail "the block deck's PDF export exited $rc: $(cat err.txt)"
  set +e; TMPDIR="$tt" bash "$here/deck-export.sh" probe.html --pdf --out probe.pdf >/dev/null 2>err.txt; rc=$?; set -e
  [ "$rc" = 0 ] || fail "the probe deck's PDF export exited $rc: $(cat err.txt)"
  sleep 1
  kill -0 "$lp" 2>/dev/null || fail "the listener stopped before the probe's export ended, so its count proves nothing"
  want="$(fills block.pdf)"; n="$(fills probe.pdf)"; c="$(cat "$tmp/count")"
  [ "$want" -gt 0 ] 2>/dev/null && [ "$n" = "$want" ] && [ "$c" = 0 ] || fail "a deck's file:// frame and its fetch to another loopback port should reach nothing: $n magenta fills where its own block alone gives $want, $c connections"
  ok "a deck's file:// frame and its fetch to another loopback port reach nothing"
  kill "$lp" 2>/dev/null || true; wait "$lp" 2>/dev/null || true; lp=""
fi

set +e; bash "$here/deck-export.sh" deck.html --pptx 2>err.txt; rc=$?; set -e
if command -v node >/dev/null 2>&1; then
  [ "$rc" = 3 ] && grep -q "DESIGN_KIT_PPTX_INSTALL=1" err.txt || { echo "FAIL: pptx without consent should exit 3 naming the variable (rc=$rc)"; cat err.txt; exit 1; }
  [ -d .cc-artifacts/design-kit/.cache/node_modules ] && { echo "FAIL: installed without consent"; exit 1; }
  grep -q ".cc-artifacts/design-kit/.cache/node_modules" err.txt || { echo "FAIL: the consent message names another cache: $(cat err.txt)"; exit 1; }
  if [ "${DESIGN_KIT_TEST_NETWORK:-0}" = "1" ]; then
    DESIGN_KIT_PPTX_INSTALL=1 bash "$here/deck-export.sh" deck.html --pptx --out out.pptx >/dev/null 2>err.txt || { echo "FAIL: pptx export"; cat err.txt; exit 1; }
    n="$(python3 -c "import zipfile;print(len([x for x in zipfile.ZipFile('out.pptx').namelist() if x.startswith('ppt/slides/slide') and x.endswith('.xml')]))")"
    [ "$n" = 3 ] || { echo "FAIL: pptx has $n slides, deck has 3"; exit 1; }
    python3 -c "import zipfile;z=zipfile.ZipFile('out.pptx');assert '42' in z.read('ppt/slides/slide3.xml').decode();assert any('notesSlide' in x for x in z.namelist())" || { echo "FAIL: pptx content"; exit 1; }
  else
    echo "note: DESIGN_KIT_TEST_NETWORK not set — pptxgenjs install path not exercised"
  fi
else
  [ "$rc" = 3 ] && grep -q "node is required" err.txt || { echo "FAIL: no node should exit 3 (rc=$rc)"; exit 1; }
fi
[ -z "$(port8123)" ] || fail "a process this harness started listens on 127.0.0.1:8123: $(port8123)"
ok "no process this harness started listens on 127.0.0.1:8123"
echo "PASS deck-export.test.sh"
