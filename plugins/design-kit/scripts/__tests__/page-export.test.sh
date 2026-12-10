#!/usr/bin/env bash
# Drives page-export.py: usage and no-browser exits; a stand-in browser's launch (sandbox, throwaway profile, NO_NETWORK flags, no file: URL), the sandbox line only when the browser's stderr names its sandbox error, else its words and "exited before answering", DESIGN_KIT_BROWSER_NO_SANDBOX=1; the 2 s limit in-process, whose cleanup ends within 12 s though browser and server ignore it, and which a browser that says its sandbox error and then hangs meets with the sandbox line; SIGTERM while its own server has not yet said it serves, which stops that server; a first URL other than the static content URL and a 404 document with a stand-in in-process; a second SIGTERM while the browser closes and the throwaway server's ephemeral port with a stand-in browser; with a real browser, a page outside the folder through a throwaway copy, a symlinked --out written through with its target's mode, a PNG's size, an inside page through a server of its own (no .preview.* touched, none left) and a running one (left), never-served pages and a name not .html through a throwaway copy, a self-navigation to a 204 listener (0 connections, nothing written), a download (no file under HOME), a 22 MB PDF within 6 s of the browser's first answer, the lowered load limit and SIGTERM once its own server and browser are up, each leaving no folder, server or file; no process it started on 127.0.0.1:8123.
# Misses: a browser other than Chromium; a page's look; TURN; the 60 s limit at its real size; a server or folder left by SIGKILL. Without a browser the second half prints SKIP, or FAIL under DESIGN_KIT_REQUIRE_BROWSER=1.
# Why, limits, history: rationale/derivations/plugin-design-kit.md § plugins/design-kit/scripts/__tests__/page-export.test.sh
set -euo pipefail
unset CLAUDE_PROJECT_DIR DESIGN_KIT_DIR DESIGN_KIT_OPEN DESIGN_KIT_OPENER DESIGN_KIT_BROWSER_NO_SANDBOX
here="$(cd "$(dirname "$0")/.." && pwd)"
tmp="$(mktemp -d)"; tmpp="$(cd "$tmp" && pwd -P)"; tt="$tmpp/tt"; mkdir "$tt"; bg=""; lp=""
free_port() { python3 -I -c 'import socket; s = socket.socket(); s.bind(("127.0.0.1", 0)); print(s.getsockname()[1]); s.close()'; }
export XDG_CACHE_HOME="$tmp/cache" DESIGN_KIT_PORT="$(free_port)" FAKE_LOG="$tmp/fake.log"
trap 'cd /; [ -z "$bg" ] || kill "$bg" 2>/dev/null || true; [ -z "$lp" ] || kill "$lp" 2>/dev/null || true; bash "$here/preview.sh" --docroot "$tmp/dk" --stop >/dev/null 2>&1 || true; pkill -f "serve.py --docroot $tmpp/" || true; [ ! -s "$tmp/deaf.pid" ] || kill -9 "$(cat "$tmp/deaf.pid")" 2>/dev/null || true; rm -rf "$tmp"' EXIT
cd "$tmp"
. "$here/__tests__/export-lib.sh"

fail() { echo "FAIL: $1"; exit 1; }
ok() { echo "ok: $1"; }
pe() { TMPDIR="$tt" python3 -I "$here/page-export.py" "$@"; }
# inproc NAME VALUE ARGS...: page-export.py's main() with render-check.py's NAME lowered to VALUE
inproc() { TMPDIR="$tt" python3 -I -c 'import importlib.util, sys
spec = importlib.util.spec_from_file_location("pe", sys.argv[1]); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
setattr(m.check, sys.argv[2], float(sys.argv[3])); sys.exit(m.main(sys.argv[4:]))' "$here/page-export.py" "$@"; }
run() { set +e; "$@" >"$tmp/out" 2>"$tmp/err"; rc=$?; set -e; }
said() { cat "$tmp/err"; }
no_part() { ! ls -A "$tmp" | grep -q '\.part$'; }

printf '<!doctype html><html><head><meta charset="utf-8"><title>d</title><style>@media print{@page{size:1280px 720px;margin:0}}body{margin:0}section{height:600px;background:#1d4ed8;color:#fff}</style></head><body><section><h1>One</h1></section></body></html>' > d.html
printf '<!doctype html><html><head><title>hang</title></head><body><script>for(;;){}</script></body></html>' > hang.html
stand_in fake
stand_in other "the stand-in failed for a reason of its own"
printf '#!/bin/sh\n[ -z "$MUTE_PID" ] || echo $$ > "$MUTE_PID"\n[ -z "$MUTE_SAY" ] || echo "$MUTE_SAY" >&2\nexec sleep 60\n' > mute
cat > own-port <<'EOF'
#!/bin/sh
ps -Ao args= | grep -F "serve.py --docroot $1/dk-export-" | sed -n 's/.* --port \([0-9]*\).*/\1/p'
EOF
chmod +x mute own-port

run pe --kind pdf --out x.pdf d.html; r1=$rc
run pe --browser "$tmp/fake" --kind pdf --board 1 --out x.pdf d.html; r2=$rc
run pe --browser "$tmp/fake" --kind png --board 1 --height 300 --out x.png d.html; r3=$rc
[ "$r1 $r2 $r3" = "2 2 2" ] && [ ! -e x.pdf ] && [ ! -e x.png ] || fail "usage errors exit 2: got $r1 $r2 $r3"
ok "usage errors exit 2"
run pe --browser /nonexistent --kind pdf --out x.pdf d.html
[ "$rc" = 3 ] && grep -q "no browser at /nonexistent" "$tmp/err" || fail "no browser at the path exits 3: rc=$rc $(said)"
ok "no browser at the path exits 3"

flags() {
  grep -q '^--user-data-dir=' "$FAKE_LOG" || return 1
  local f; for f in "${nonet[@]}"; do grep -qxF -- "$f" "$FAKE_LOG" || return 1; done
}
sbx_line="dk export: the browser's sandbox could not start here; set DESIGN_KIT_BROWSER_NO_SANDBOX=1 to export without it (page script then runs outside the OS sandbox)"
exited="dk export: the browser exited before answering (see its error above)"
printf 'OLD' > out.pdf
run pe --browser "$tmp/fake" --kind pdf --out out.pdf d.html
if [ "$(id -u)" = 0 ]; then grep -qx -- --no-sandbox "$FAKE_LOG" || fail "as root the launch lacks --no-sandbox"
else ! grep -qx -- --no-sandbox "$FAKE_LOG" || fail "--no-sandbox without root or DESIGN_KIT_BROWSER_NO_SANDBOX=1"; fi
[ "$rc" = 4 ] && launched && flags || fail "the launch: rc=$rc, arguments: $(cat "$FAKE_LOG" 2>/dev/null)"
ok "the launch keeps the sandbox, a throwaway profile and no network"
if [ "$(id -u)" = 0 ]; then echo "SKIP: root has no sandbox to start"
else grep -qxF "$sbx_line" "$tmp/err" || fail "a sandbox that cannot start: $(said)"; ok "a sandbox that cannot start gives its line and exit 4"; fi
[ "$(cat out.pdf)" = OLD ] && no_part && left || fail "a failed export left: out.pdf $(head -c 20 out.pdf), $(ls -A "$tmp" "$tt")"
ok "a failed export keeps the earlier file and leaves no folder or server"
run pe --browser "$tmp/other" --kind pdf --out out.pdf d.html
[ "$rc" = 4 ] && [ "$(tail -n 2 "$tmp/err")" = "the stand-in failed for a reason of its own
$exited" ] && ! grep -q "could not start here" "$tmp/err" && left || fail "a browser that exits for another reason: rc=$rc $(said)"
ok "a browser that exits without the sandbox error gets its own words, not the sandbox line"

off_why="DESIGN_KIT_BROWSER_NO_SANDBOX=1"; [ "$(id -u)" != 0 ] || off_why="running as root"
export DESIGN_KIT_BROWSER_NO_SANDBOX=1
run pe --browser "$tmp/fake" --kind pdf --out out.pdf d.html
unset DESIGN_KIT_BROWSER_NO_SANDBOX
[ "$rc" = 4 ] && grep -qx -- --no-sandbox "$FAKE_LOG" && grep -qF "the browser's sandbox is off ($off_why)" "$tmp/err" \
  && grep -qxF "$exited" "$tmp/err" && ! grep -q "could not start here" "$tmp/err" && left \
  || fail "DESIGN_KIT_BROWSER_NO_SANDBOX=1: rc=$rc $(said)"
ok "DESIGN_KIT_BROWSER_NO_SANDBOX=1 turns the sandbox off and says so"

cat > deaf.py <<'EOF'
import os, signal, socket, sys, time
signal.signal(signal.SIGTERM, signal.SIG_IGN)
s = socket.socket(); s.bind(("127.0.0.1", int(sys.argv[sys.argv.index("--port") + 1]))); s.listen(4)
with open(os.environ["DEAF_PID"], "w") as fh:
    fh.write(str(os.getpid()))
if not os.environ.get("DEAF_QUIET"):
    print("design-kit: serving a stand-in", flush=True)
time.sleep(60)
EOF
# with_server: page-export.py's main() with a 2 s limit and argv[2] started in place of serve.py
with_server='import importlib.util, sys
spec = importlib.util.spec_from_file_location("pe", sys.argv[1]); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
m.check.TOTAL_S, m.SERVE = 2.0, sys.argv[2]; sys.exit(m.main(sys.argv[3:]))'
began=$SECONDS
run env TMPDIR="$tt" DEAF_PID="$tmp/deaf.pid" MUTE_PID="$tmp/mute.pid" python3 -I -c "$with_server" "$here/page-export.py" "$tmp/deaf.py" --browser "$tmp/mute" --kind pdf --out t.pdf d.html
took=$((SECONDS - began))
[ "$rc" = 4 ] && grep -qF "the export ran past 2 s; nothing was exported" "$tmp/err" && [ "$took" -lt 12 ] && [ ! -e t.pdf ] && left \
  && ! kill -0 "$(cat "$tmp/deaf.pid")" 2>/dev/null && ! kill -0 "$(cat "$tmp/mute.pid")" 2>/dev/null \
  || fail "the 2 s limit, with a browser that never answers and a server that ignores SIGTERM: rc=$rc after $took s: $(said)"
ok "the 2 s limit ends a browser that never answers, and the cleanup ends both within 12 s"
if [ "$(id -u)" = 0 ]; then echo "SKIP: root has no sandbox to start"
else
  export MUTE_SAY="No usable sandbox!"
  run inproc TOTAL_S 2 --browser "$tmp/mute" --kind pdf --out t.pdf d.html
  unset MUTE_SAY
  [ "$rc" = 4 ] && grep -qxF "$sbx_line" "$tmp/err" && ! grep -q "ran past" "$tmp/err" && [ ! -e t.pdf ] && left \
    || fail "a browser that says its sandbox error and then hangs: rc=$rc $(said)"
  ok "a browser that says its sandbox error and then hangs gets the sandbox line at the limit, not the limit's"
fi
rm -f "$tmp/deaf.pid"
env TMPDIR="$tt" DEAF_PID="$tmp/deaf.pid" DEAF_QUIET=1 python3 -I -c "$with_server" "$here/page-export.py" "$tmp/deaf.py" --browser "$tmp/fake" --kind pdf --out q.pdf d.html \
  >"$tmp/out" 2>"$tmp/err" & bg=$!
for _ in $(seq 100); do [ -s "$tmp/deaf.pid" ] && break; sleep 0.1; done
[ -s "$tmp/deaf.pid" ] || fail "the stand-in server did not start in 10 s: $(said)"
kill -TERM "$bg"
set +e; wait "$bg"; rc=$?; set -e; bg=""
[ "$rc" = 4 ] && [ ! -e q.pdf ] && left && ! kill -0 "$(cat "$tmp/deaf.pid")" 2>/dev/null \
  || fail "SIGTERM while the export waits for its own server: rc=$rc $(said)"
ok "SIGTERM while the export waits for its own server to say it serves stops that server"

cat > stub.py <<'EOF'
import base64, importlib.util, sys
spec = importlib.util.spec_from_file_location("pe", sys.argv[1]); pe = importlib.util.module_from_spec(spec); spec.loader.exec_module(pe)
origin, rel = "http://127.0.0.1:1", "decks/d.html"
good = origin + pe.check.m.isolate.content_url(rel, "s")
class Ch:
    deadline = float("inf")
    def __init__(self, first, status):
        self.navs = {"S": ["about:blank", first]}
        self.events = [{"sessionId": "S", "method": "Network.responseReceived",
                        "params": {"type": "Document", "frameId": "F", "response": {"status": status}}}] if status else []
    def call(self, method, params=None, session=None):
        return {"Page.navigate": {"frameId": "F"}, "Page.createIsolatedWorld": {"executionContextId": 1}, "Page.printToPDF": {"stream": "H"},
                "IO.read": {"base64Encoded": True, "data": base64.b64encode(b"%PDF").decode(), "eof": True}}.get(method, {})
    def open(self, w, h):
        return "T", "S"
    def fenced(self, *a):
        pass
    def wait_for(self, sid, method, timeout):
        return True
    def evaluate(self, *a):
        return True
for name, first, status in (("control", good, None), ("first", origin + "/" + rel + "?static=1", None), ("http404", good, 404)):
    got = []
    try:
        pe.render(Ch(first, status), good, rel, origin, "pdf", 1280, 720, got.append)
        print(name + ": exported " + b"".join(got).decode())
    except pe.Failed as exc:
        print("%s: %s" % (name, exc))
EOF
run env TMPDIR="$tt" python3 -I stub.py "$here/page-export.py"
[ "$rc" = 0 ] && grep -qx "control: exported %PDF" "$tmp/out" || fail "render() with a stand-in browser: rc=$rc $(cat "$tmp/out") $(said)"
grep -qx "first: the server did not send the page to its static content URL" "$tmp/out" || fail "a first URL that is not the static content URL: $(cat "$tmp/out")"
ok "a first URL that is not the static content URL exports nothing"
grep -qx "http404: the page did not load: HTTP 404" "$tmp/out" || fail "a 404 document: $(cat "$tmp/out")"
ok "a 404 document exports nothing"

cat > twice <<'EOF'
#!/bin/bash
IFS= read -r -d '' line <&3 || exit 0
"$(dirname "$0")/own-port" "$TWICE_TMP" > "$TWICE_LOG"
kill -TERM "$PPID" && echo term >> "$TWICE_LOG"
IFS= read -r -d '' line <&3 || exit 0
kill -TERM "$PPID" && echo term >> "$TWICE_LOG"
sleep 1
EOF
chmod +x twice
run env -u DESIGN_KIT_PORT TWICE_LOG="$tmp/twice.log" TWICE_TMP="$tt" TMPDIR="$tt" python3 -I "$here/page-export.py" --browser "$tmp/twice" --kind pdf --out w.pdf d.html
[ "$rc" = 4 ] && [ "$(grep -cx term "$tmp/twice.log")" = 2 ] && [ ! -e w.pdf ] && no_part && left \
  || fail "a second SIGTERM while the browser closes: rc=$rc $(said) $(cat "$tmp/twice.log" 2>/dev/null) $(ls -A "$tt")"
ok "a second SIGTERM while the browser closes leaves no folder, profile, server or file"
port="$(head -n 1 "$tmp/twice.log")"
case "$port" in '' | *[!0-9]*) fail "the throwaway server's port: '$port'" ;; esac
[ "$port" != 8123 ] && { [ "$port" -lt 8124 ] || [ "$port" -gt 8139 ]; } || fail "the throwaway server took port $port"
ok "the throwaway server takes an ephemeral port, not 8123 or 8124-8139"

if ! browser="$(bash "$here/board-export.sh" --which 2>/dev/null)"; then
  [ "${DESIGN_KIT_REQUIRE_BROWSER:-}" != 1 ] || fail "no Chromium-family browser found and DESIGN_KIT_REQUIRE_BROWSER=1"
  echo "SKIP: no Chromium-family browser; the browser half did not run"
  [ -z "$(port8123)" ] || fail "a process this harness started listens on 127.0.0.1:8123: $(port8123)"
  echo "PASS page-export.test.sh"; exit 0
fi

run pe --browser "$browser" --kind pdf --out o.pdf d.html
[ "$rc" = 0 ] && [ "$(head -c 4 o.pdf)" = "%PDF" ] && grep -q "exported from a throwaway copy, without the files beside it" "$tmp/err" && [ ! -s "$tmp/out" ] && left \
  || fail "a page outside the folder: rc=$rc $(said) $(ls -A "$tt")"
ok "a page outside the folder exports from a throwaway copy that is gone after"
mode_of() { python3 -I -c 'import os, sys; print("%o" % (os.stat(sys.argv[1]).st_mode & 0o777))' "$1" 2>/dev/null || true; }
was_umask="$(umask)"; umask 022
run pe --browser "$browser" --kind pdf --out m.pdf d.html
umask "$was_umask"
[ "$rc" = 0 ] && [ "$(mode_of m.pdf)" = 644 ] || fail "an export under umask 022: rc=$rc, mode $(mode_of m.pdf): $(said)"
ok "an exported PDF is 0644 under umask 022, as the CLI wrote it"
mkdir kept; printf 'OLD' > kept/target.pdf; chmod 600 kept/target.pdf; ln -s kept/target.pdf link.pdf
run pe --browser "$browser" --kind pdf --out link.pdf d.html
[ "$rc" = 0 ] && [ -L link.pdf ] && [ "$(readlink link.pdf)" = kept/target.pdf ] && [ "$(head -c 4 kept/target.pdf)" = "%PDF" ] && [ "$(mode_of kept/target.pdf)" = 600 ] \
  && [ "$(ls -A kept)" = target.pdf ] || fail "a symlink at --out: rc=$rc, $(ls -l link.pdf kept): $(said)"
ok "a symlink at --out is written through to its target, which keeps its mode"

run pe --browser "$browser" --kind png --board 1 --width 400 --height 300 --out p.png d.html
size="$(python3 -I -c 'import struct, sys; d = open(sys.argv[1], "rb").read(24); print("%dx%d" % struct.unpack(">II", d[16:24]))' p.png 2>/dev/null || true)"
[ "$rc" = 0 ] && [ "$size" = 400x300 ] && left || fail "a PNG of 400 x 300: rc=$rc, $size: $(said)"
ok "a PNG is --width by --height"

dk="$tmp/dk"; mkdir -p "$dk/decks" "$dk/auth" "$dk/artifacts/.versions/a"; dkp="$(cd "$dk" && pwd -P)"
cp d.html "$dk/decks/d.html"; cp d.html "$dk/auth/a.html"; cp d.html "$dk/artifacts/.versions/a/v1.html"; cp d.html "$dk/decks/d.txt"
export DESIGN_KIT_DIR="$dk"
bash "$here/preview.sh" --docroot "$dk" >/dev/null; bash "$here/preview.sh" --docroot "$dk" --stop >/dev/null
stamp() { python3 -I -c 'import os, sys; print(" ".join("%s:%d" % (n, os.stat(os.path.join(sys.argv[1], n)).st_mtime_ns) for n in sorted(os.listdir(sys.argv[1])) if n.startswith(".preview.")))' "$dk"; }
before="$(stamp)"
run pe --browser "$browser" --kind pdf --out i.pdf "$dk/decks/d.html"
[ "$rc" = 0 ] && [ "$(head -c 4 i.pdf)" = "%PDF" ] && ! grep -q throwaway "$tmp/err" && [ "$(stamp)" = "$before" ] && [ ! -e "$dk/.preview.pid" ] \
  && ! pgrep -f "serve.py --docroot $dkp --port" >/dev/null && left || fail "an inside page, no server running: rc=$rc, .preview.* $before then $(stamp): $(said)"
ok "an inside page with no server running exports through a server of its own: no .preview.* file touched, none left"
bash "$here/preview.sh" --docroot "$dk" >/dev/null
pid="$(cat "$dk/.preview.pid")"
run pe --browser "$browser" --kind pdf --out j.pdf "$dk/decks/d.html"
[ "$rc" = 0 ] && [ "$(head -c 4 j.pdf)" = "%PDF" ] && kill -0 "$pid" && [ "$(cat "$dk/.preview.pid" 2>/dev/null)" = "$pid" ] \
  && [ "$(pgrep -f "serve.py --docroot $dkp --port" | wc -l | tr -d ' ')" = 1 ] || fail "an inside page, a server running: rc=$rc $(said)"
ok "an inside page through a running server, left running"
bash "$here/preview.sh" --docroot "$dk" --stop >/dev/null
for p in artifacts/.versions/a/v1.html auth/a.html decks/d.txt; do
  rm -f n.pdf
  run pe --browser "$browser" --kind pdf --out n.pdf "$dk/$p"
  [ "$rc" = 0 ] && [ "$(head -c 4 n.pdf)" = "%PDF" ] && grep -q "exported from a throwaway copy, without the files beside it" "$tmp/err" && left || fail "$p: rc=$rc $(said)"
done
ok "a .versions page, an auth/ page and a name not .html export from a throwaway copy"
unset DESIGN_KIT_DIR

listen "$tmp/port" "$tmp/count" 204
printf '<!doctype html><html><head><title>away</title></head><body><script>location.href = "http://127.0.0.1:%s/";</script></body></html>' "$(cat "$tmp/port")" > away.html
run pe --browser "$browser" --kind pdf --out a.pdf away.html
sleep 1
kill -0 "$lp" 2>/dev/null || fail "the listener stopped before the export ended, so its count proves nothing"
[ "$rc" = 4 ] && grep -qxF "dk export: the page navigated away from itself; nothing was exported" "$tmp/err" && [ ! -e a.pdf ] && [ "$(cat "$tmp/count")" = 0 ] && left \
  || fail "a page that navigates itself to a loopback port answering 204: rc=$rc, $(cat "$tmp/count") connections: $(said)"
ok "a page that navigates itself to a loopback port answering 204 reaches it 0 times and exports nothing"
kill "$lp" 2>/dev/null || true; lp=""

mkdir home
printf '<!doctype html><html><head><title>dl</title></head><body><a id="a" href="data:text/plain,probe" download="dk-download-probe.txt">d</a><script>document.getElementById("a").click();</script></body></html>' > dl.html
run env HOME="$tmp/home" TMPDIR="$tt" python3 -I "$here/page-export.py" --browser "$browser" --kind pdf --out dl.pdf dl.html
sleep 1
found="$(find "$tmp" \( -name 'dk-download-probe*' -o -name '*.crdownload' \) -print)"
[ "$rc" = 0 ] && [ -z "$found" ] && left || fail "a page that clicks a download link: rc=$rc, found $found: $(said)"
ok "a page that clicks a download link leaves no file"

python3 -I - big.html <<'PY'
import base64, os, struct, sys, zlib
def png(w, h):
    chunk = lambda k, d: struct.pack(">I", len(d)) + k + d + struct.pack(">I", zlib.crc32(k + d) & 0xffffffff)
    raw = b"".join(b"\0" + os.urandom(w * 3) for _ in range(h))
    return b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(raw, 0)) + chunk(b"IEND", b"")
slides = "".join('<section><img src="data:image/png;base64,%s" style="width:640px"></section>' % base64.b64encode(png(1500, 1000)).decode() for _ in range(5))
with open(sys.argv[1], "w") as fh:
    fh.write('<!doctype html><html><head><meta charset="utf-8"><style>@media print{@page{size:1280px 720px;margin:0}section{break-after:page}}body{margin:0}section{height:720px}</style></head><body>' + slides + '</body></html>')
PY
# 6 s from the browser's first answer, not from its launch: a cold browser took over 10 s on CI (render-check.py START_S)
run env TMPDIR="$tt" python3 -I -c 'import importlib.util, sys, time
spec = importlib.util.spec_from_file_location("pe", sys.argv[1]); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
render = m.render
def timed(ch, *a):
    ch.call("Browser.getVersion")
    ch.deadline = time.monotonic() + 6
    render(ch, *a)
m.render = timed; sys.exit(m.main(sys.argv[2:]))' "$here/page-export.py" --browser "$browser" --kind pdf --out big.pdf big.html
bytes=0; [ ! -e big.pdf ] || bytes="$(wc -c < big.pdf | tr -d ' ')"
[ "$rc" = 0 ] && [ "$(head -c 4 big.pdf)" = "%PDF" ] && [ "$bytes" -gt 20000000 ] && left \
  || fail "a PDF of 22 MB within 6 s of the browser's first answer: rc=$rc, $bytes bytes: $(said)"
ok "a PDF of over 20 MB exports within 6 s of the browser's first answer"
rm -f big.html big.pdf

run inproc LOAD_S 1 --browser "$browser" --kind pdf --out h.pdf hang.html
[ "$rc" = 4 ] && grep -qF "the page did not finish loading in 1 s; nothing was exported" "$tmp/err" && [ ! -e h.pdf ] && left \
  || fail "a page that never loads: rc=$rc $(said)"
ok "a page that never loads ends at the lowered load limit"
TMPDIR="$tt" python3 -I "$here/page-export.py" --browser "$browser" --kind pdf --out s.pdf hang.html >"$tmp/out" 2>"$tmp/err" & bg=$!
up=""
for _ in $(seq 100); do
  sp="$("$tmp/own-port" "$tt" | head -n 1)"
  [ -n "$sp" ] && (exec 3<>"/dev/tcp/127.0.0.1/$sp") 2>/dev/null && pgrep -f -- "--user-data-dir=$tt/dk-check-" >/dev/null && { up=1; break; }
  sleep 0.1
done
[ -n "$up" ] || fail "the export's own server and browser were not up in 10 s: $(said)"
kill -TERM "$bg"
set +e; wait "$bg"; rc=$?; set -e; bg=""
[ "$rc" = 4 ] && [ ! -e s.pdf ] && no_part && left || fail "SIGTERM: rc=$rc $(said) $(ls -A "$tt")"
ok "SIGTERM once the export's own server and browser are up leaves no folder, server or file"

[ -z "$(port8123)" ] || fail "a process this harness started listens on 127.0.0.1:8123: $(port8123)"
ok "no process this harness started listens on 127.0.0.1:8123"
echo "PASS page-export.test.sh"
