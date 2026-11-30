#!/usr/bin/env bash
# Drives page-export.py: usage and no-browser exits; a stand-in browser's launch (sandbox, throwaway profile, NO_NETWORK flags, no file: URL), a sandbox that cannot start, DESIGN_KIT_BROWSER_NO_SANDBOX=1, the 2 s limit in-process; a first URL other than the static content URL and a 404 document with a stand-in in-process; a second SIGTERM while the browser closes and the throwaway server's port with a stand-in browser; with a real browser, a page outside the folder through a throwaway copy, a PNG's size, an inside page through a started and a running server, never-served pages, a page that navigates away, the lowered load limit and SIGTERM, each leaving no folder, server or file; 127.0.0.1:8123 as before.
# Misses: a browser other than Chromium; a page's look; preconnect and TURN; the 60 s limit at its real size; a server or folder left by SIGKILL. Without a browser the second half prints SKIP, or FAIL under DESIGN_KIT_REQUIRE_BROWSER=1.
# Why, limits, history: rationale/derivations/plugin-design-kit.md § plugins/design-kit/scripts/__tests__/page-export.test.sh
set -euo pipefail
unset CLAUDE_PROJECT_DIR DESIGN_KIT_DIR DESIGN_KIT_OPEN DESIGN_KIT_OPENER DESIGN_KIT_BROWSER_NO_SANDBOX
here="$(cd "$(dirname "$0")/.." && pwd)"
tmp="$(mktemp -d)"; tt="$(cd "$tmp" && pwd -P)/tt"; mkdir "$tt"; bg=""
free_port() { python3 -I -c 'import socket; s = socket.socket(); s.bind(("127.0.0.1", 0)); print(s.getsockname()[1]); s.close()'; }
export XDG_CACHE_HOME="$tmp/cache" DESIGN_KIT_PORT="$(free_port)" FAKE_LOG="$tmp/fake.log"
trap 'cd /; [ -z "$bg" ] || kill "$bg" 2>/dev/null || true; bash "$here/preview.sh" --docroot "$tmp/dk" --stop >/dev/null 2>&1 || true; pkill -f "serve.py --docroot $tt/" || true; rm -rf "$tmp"' EXIT
cd "$tmp"

fail() { echo "FAIL: $1"; exit 1; }
ok() { echo "ok: $1"; }
pe() { TMPDIR="$tt" python3 -I "$here/page-export.py" "$@"; }
# inproc NAME VALUE ARGS...: page-export.py's main() with render-check.py's NAME lowered to VALUE
inproc() { TMPDIR="$tt" python3 -I -c 'import importlib.util, sys
spec = importlib.util.spec_from_file_location("pe", sys.argv[1]); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
setattr(m.check, sys.argv[2], float(sys.argv[3])); sys.exit(m.main(sys.argv[4:]))' "$here/page-export.py" "$@"; }
run() { set +e; "$@" >"$tmp/out" 2>"$tmp/err"; rc=$?; set -e; }
said() { cat "$tmp/err"; }
left() { [ -z "$(ls -A "$tt")" ] && ! pgrep -f "serve.py --docroot $tt/" >/dev/null; }
no_part() { ! ls -A "$tmp" | grep -q '\.part$'; }
port8123() { python3 -I -c 'import socket; s = socket.socket(); s.settimeout(1); print("up" if s.connect_ex(("127.0.0.1", 8123)) == 0 else "down"); s.close()'; }
was8123="$(port8123)"
same8123() { local now; now="$(port8123)"; [ "$now" = "$was8123" ] || fail "127.0.0.1:8123 was $was8123 before the harness and is $now after"; ok "127.0.0.1:8123 as it was before"; }

printf '<!doctype html><html><head><meta charset="utf-8"><title>d</title><style>@media print{@page{size:1280px 720px;margin:0}}body{margin:0}section{height:600px;background:#1d4ed8;color:#fff}</style></head><body><section><h1>One</h1></section></body></html>' > d.html
printf '<!doctype html><html><head><title>away</title></head><body><script>location.href = "http://127.0.0.1:%s/";</script></body></html>' "$(free_port)" > away.html
printf '<!doctype html><html><head><title>hang</title></head><body><script>for(;;){}</script></body></html>' > hang.html
cat > fake <<'EOF'
#!/bin/sh
: > "$FAKE_LOG"
for a in "$@"; do printf '%s\n' "$a" >> "$FAKE_LOG"; done
echo "No usable sandbox!" >&2
exit 1
EOF
printf '#!/bin/sh\nexec sleep 60\n' > mute
chmod +x fake mute

run pe --kind pdf --out x.pdf d.html; r1=$rc
run pe --browser "$tmp/fake" --kind pdf --board 1 --out x.pdf d.html; r2=$rc
run pe --browser "$tmp/fake" --kind png --board 1 --height 300 --out x.png d.html; r3=$rc
[ "$r1 $r2 $r3" = "2 2 2" ] && [ ! -e x.pdf ] && [ ! -e x.png ] || fail "usage errors exit 2: got $r1 $r2 $r3"
ok "usage errors exit 2"
run pe --browser /nonexistent --kind pdf --out x.pdf d.html
[ "$rc" = 3 ] && grep -q "no browser at /nonexistent" "$tmp/err" || fail "no browser at the path exits 3: rc=$rc $(said)"
ok "no browser at the path exits 3"

nonet=("--proxy-server=http://127.0.0.1:9" "--host-resolver-rules=MAP * ~NOTFOUND, EXCLUDE 127.0.0.1"
       "--webrtc-ip-handling-policy=disable_non_proxied_udp" "--force-webrtc-ip-handling-policy=disable_non_proxied_udp")
launched() {
  grep -q '^--user-data-dir=' "$FAKE_LOG" && grep -qx -- --remote-debugging-pipe "$FAKE_LOG" && [ "$(tail -n 1 "$FAKE_LOG")" = about:blank ] || return 1
  local f; for f in "${nonet[@]}"; do grep -qxF -- "$f" "$FAKE_LOG" || return 1; done
  ! grep -qE 'file:|--print-to-pdf|--screenshot' "$FAKE_LOG"
}
sbx_line="dk export: the browser's sandbox could not start here; set DESIGN_KIT_BROWSER_NO_SANDBOX=1 to export without it (page script then runs outside the OS sandbox)"
printf 'OLD' > out.pdf
run pe --browser "$tmp/fake" --kind pdf --out out.pdf d.html
if [ "$(id -u)" = 0 ]; then grep -qx -- --no-sandbox "$FAKE_LOG" || fail "as root the launch lacks --no-sandbox"
else ! grep -qx -- --no-sandbox "$FAKE_LOG" || fail "--no-sandbox without root or DESIGN_KIT_BROWSER_NO_SANDBOX=1"; fi
[ "$rc" = 4 ] && launched || fail "the launch: rc=$rc, arguments: $(cat "$FAKE_LOG" 2>/dev/null)"
ok "the launch keeps the sandbox, a throwaway profile and no network"
if [ "$(id -u)" = 0 ]; then echo "SKIP: root has no sandbox to start"
else grep -qxF "$sbx_line" "$tmp/err" || fail "a sandbox that cannot start: $(said)"; ok "a sandbox that cannot start gives its line and exit 4"; fi
[ "$(cat out.pdf)" = OLD ] && no_part && left || fail "a failed export left: out.pdf $(head -c 20 out.pdf), $(ls -A "$tmp" "$tt")"
ok "a failed export keeps the earlier file and leaves no folder or server"

off_why="DESIGN_KIT_BROWSER_NO_SANDBOX=1"; [ "$(id -u)" != 0 ] || off_why="running as root"
export DESIGN_KIT_BROWSER_NO_SANDBOX=1
run pe --browser "$tmp/fake" --kind pdf --out out.pdf d.html
unset DESIGN_KIT_BROWSER_NO_SANDBOX
[ "$rc" = 4 ] && grep -qx -- --no-sandbox "$FAKE_LOG" && grep -qF "the browser's sandbox is off ($off_why)" "$tmp/err" \
  && grep -q "dk export: the browser failed" "$tmp/err" && ! grep -q "could not start here" "$tmp/err" && left \
  || fail "DESIGN_KIT_BROWSER_NO_SANDBOX=1: rc=$rc $(said)"
ok "DESIGN_KIT_BROWSER_NO_SANDBOX=1 turns the sandbox off and says so"

began=$SECONDS
run inproc TOTAL_S 2 --browser "$tmp/mute" --kind pdf --out t.pdf d.html
took=$((SECONDS - began))
[ "$rc" = 4 ] && grep -qF "the export ran past 2 s; nothing was exported" "$tmp/err" && [ "$took" -lt 25 ] && [ ! -e t.pdf ] && left \
  || fail "the 2 s limit: rc=$rc after $took s: $(said)"
ok "the 2 s limit ends a browser that never answers"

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
        return {"Page.navigate": {"frameId": "F"}, "Page.createIsolatedWorld": {"executionContextId": 1},
                "Page.printToPDF": {"data": base64.b64encode(b"%PDF").decode()}}.get(method, {})
    def open(self, w, h):
        return "T", "S"
    def wait_for(self, sid, method, timeout):
        return True
    def evaluate(self, *a):
        return True
for name, first, status in (("control", good, None), ("first", origin + "/" + rel + "?static=1", None), ("http404", good, 404)):
    try:
        pe.render(Ch(first, status), good, rel, origin, "pdf", 1280, 720)
        print(name + ": exported")
    except pe.Failed as exc:
        print("%s: %s" % (name, exc))
EOF
run env TMPDIR="$tt" python3 -I stub.py "$here/page-export.py"
[ "$rc" = 0 ] && grep -qx "control: exported" "$tmp/out" || fail "render() with a stand-in browser: rc=$rc $(cat "$tmp/out") $(said)"
grep -qx "first: the server did not send the page to its static content URL" "$tmp/out" || fail "a first URL that is not the static content URL: $(cat "$tmp/out")"
ok "a first URL that is not the static content URL exports nothing"
grep -qx "http404: the page did not load: HTTP 404" "$tmp/out" || fail "a 404 document: $(cat "$tmp/out")"
ok "a 404 document exports nothing"

cat > twice <<'EOF'
#!/bin/bash
IFS= read -r -d '' line <&3 || exit 0
cat "$TMPDIR"/dk-export-*/.preview.port > "$TWICE_LOG" 2>/dev/null
kill -TERM "$PPID" && echo term >> "$TWICE_LOG"
IFS= read -r -d '' line <&3 || exit 0
kill -TERM "$PPID" && echo term >> "$TWICE_LOG"
sleep 1
EOF
chmod +x twice
run env -u DESIGN_KIT_PORT TWICE_LOG="$tmp/twice.log" TMPDIR="$tt" python3 -I "$here/page-export.py" --browser "$tmp/twice" --kind pdf --out w.pdf d.html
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
  same8123; echo "PASS page-export.test.sh"; exit 0
fi

run pe --browser "$browser" --kind pdf --out o.pdf d.html
[ "$rc" = 0 ] && [ "$(head -c 4 o.pdf)" = "%PDF" ] && grep -q "exported from a throwaway copy, without the files beside it" "$tmp/err" && [ ! -s "$tmp/out" ] && left \
  || fail "a page outside the folder: rc=$rc $(said) $(ls -A "$tt")"
ok "a page outside the folder exports from a throwaway copy that is gone after"
was_umask="$(umask)"; umask 022
run pe --browser "$browser" --kind pdf --out m.pdf d.html
umask "$was_umask"
mode="$(python3 -I -c 'import os, sys; print("%o" % (os.stat(sys.argv[1]).st_mode & 0o777))' m.pdf 2>/dev/null || true)"
[ "$rc" = 0 ] && [ "$mode" = 644 ] || fail "an export under umask 022: rc=$rc, mode $mode: $(said)"
ok "an exported PDF is 0644 under umask 022, as the CLI wrote it"

run pe --browser "$browser" --kind png --board 1 --width 400 --height 300 --out p.png d.html
size="$(python3 -I -c 'import struct, sys; d = open(sys.argv[1], "rb").read(24); print("%dx%d" % struct.unpack(">II", d[16:24]))' p.png 2>/dev/null || true)"
[ "$rc" = 0 ] && [ "$size" = 400x300 ] && left || fail "a PNG of 400 x 300: rc=$rc, $size: $(said)"
ok "a PNG is --width by --height"

dk="$tmp/dk"; mkdir -p "$dk/decks" "$dk/auth" "$dk/.x"; dkp="$(cd "$dk" && pwd -P)"
cp d.html "$dk/decks/d.html"; cp d.html "$dk/auth/a.html"; cp d.html "$dk/.x/b.html"
export DESIGN_KIT_DIR="$dk"
run pe --browser "$browser" --kind pdf --out i.pdf "$dk/decks/d.html"
[ "$rc" = 0 ] && [ "$(head -c 4 i.pdf)" = "%PDF" ] && ! grep -q throwaway "$tmp/err" && [ ! -e "$dk/.preview.pid" ] \
  && ! pgrep -f "serve.py --docroot $dkp --port" >/dev/null && left || fail "an inside page, no server running: rc=$rc $(said)"
ok "an inside page through a server started for it, stopped after"
bash "$here/preview.sh" --docroot "$dk" >/dev/null
pid="$(cat "$dk/.preview.pid")"
run pe --browser "$browser" --kind pdf --out j.pdf "$dk/decks/d.html"
[ "$rc" = 0 ] && [ "$(head -c 4 j.pdf)" = "%PDF" ] && kill -0 "$pid" && [ "$(cat "$dk/.preview.pid" 2>/dev/null)" = "$pid" ] \
  || fail "an inside page, a server running: rc=$rc $(said)"
ok "an inside page through a running server, left running"
bash "$here/preview.sh" --docroot "$dk" --stop >/dev/null
for p in auth/a.html .x/b.html; do
  run pe --browser "$browser" --kind pdf --out n.pdf "$dk/$p"
  [ "$rc" = 2 ] && grep -q "is never served" "$tmp/err" && [ ! -e n.pdf ] || fail "$p: rc=$rc $(said)"
done
ok "a page the server never serves exits 2 with its reason"
unset DESIGN_KIT_DIR

run pe --browser "$browser" --kind pdf --out a.pdf away.html
[ "$rc" = 4 ] && grep -qxF "dk export: the page navigated away from itself; nothing was exported" "$tmp/err" && [ ! -e a.pdf ] && left \
  || fail "a page that navigates away: rc=$rc $(said)"
ok "a page that navigates away exports nothing"

run inproc LOAD_S 1 --browser "$browser" --kind pdf --out h.pdf hang.html
[ "$rc" = 4 ] && grep -qF "the page did not finish loading in 1 s; nothing was exported" "$tmp/err" && [ ! -e h.pdf ] && left \
  || fail "a page that never loads: rc=$rc $(said)"
ok "a page that never loads ends at the lowered load limit"
TMPDIR="$tt" python3 -I "$here/page-export.py" --browser "$browser" --kind pdf --out s.pdf hang.html >"$tmp/out" 2>"$tmp/err" & bg=$!
sleep 3; kill -TERM "$bg"
set +e; wait "$bg"; rc=$?; set -e; bg=""
[ "$rc" = 4 ] && [ ! -e s.pdf ] && no_part && left || fail "SIGTERM: rc=$rc $(said) $(ls -A "$tt")"
ok "SIGTERM leaves no folder, server or file"

same8123
echo "PASS page-export.test.sh"
