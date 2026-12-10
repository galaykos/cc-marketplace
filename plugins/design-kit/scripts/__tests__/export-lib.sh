# export-lib.sh, sourced by the export harnesses, dk.test.sh, check.test.sh and snapshot.test.sh once $tmp (the harness's temp dir) is set: nonet (render-check.py's NO_NETWORK, read from it), stand_in, devtools_stand_in, launched, listen, pdfis, port8123 and left (which reads $tt, page-export.py's TMPDIR).
# Misses: port8123 sees only a process whose arguments name $tmp, through /proc (else lsof, else it says it cannot look); launched reads a stand-in's arguments, not what a real browser did with them.
# Why, limits, history: rationale/derivations/plugin-design-kit.md § plugins/design-kit/scripts/__tests__/export-lib.sh
nonet=()
while IFS= read -r flag; do nonet+=("$flag"); done < <(python3 -I -c 'import importlib.util, sys
spec = importlib.util.spec_from_file_location("rc", sys.argv[1]); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
print("\n".join(m.NO_NETWORK))' "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/render-check.py")
[ "${#nonet[@]}" -gt 0 ] || { echo "FAIL: render-check.py's NO_NETWORK could not be read"; exit 1; }

# stand_in <path> [<line>]: a browser that writes its arguments to $FAKE_LOG, says <line> on stderr (Chrome's sandbox error unless given) and exits 1
stand_in() {
  { printf '#!/bin/sh\n'; cat <<'EOF'
: > "$FAKE_LOG"
for a in "$@"; do printf '%s\n' "$a" >> "$FAKE_LOG"; done
EOF
    printf 'echo %s >&2\nexit 1\n' "'${2:-No usable sandbox!}'"; } > "$1"
  chmod +x "$1"
}

# devtools_stand_in <path>: a browser that speaks the DevTools pipe and needs no Chrome. It lays out Chrome's singleton folder in its TMPDIR as given (relative
# stays relative, as Chrome's does; it runs on when its profile is already gone, as a browser its driver lost would) and a dot temp file beside it, as a Chrome
# killed while it starts leaves one (STAND_IN_TEMP=0: none), and appends each command's method, then
# "eof" on its pipe's end before it exits, to STAND_IN_LOG: a stand-in its driver killed never writes "eof". STAND_IN_TABS=0 answers no tab ids;
# STAND_IN_LOAD=1 sends the load event after Page.navigate; STAND_IN_READ: one (answer one command, exit), deaf (answer one, stop reading), slow (answer one,
# read on 1.5 s later), deaf-at:<method> (stop reading once a command naming it begins); STAND_IN_CLOSE: answer (default), never, quit (exit unanswered),
# slow (2 s, then "closed" in the log, then exit).
devtools_stand_in() {
  # macOS's temp dir is so deep that the browser keeps the TMPDIR given, and a killed one's temp files stay there
  [ "${#tmp}" -le 25 ] || { export STAND_IN_TEMP=0; echo "SKIP: $tmp is too deep for a browser's TMPDIR in its profile: a killed browser's temp files are not checked"; }
  cat > "$1" <<'PY'
#!/usr/bin/env python3
import json, os, sys, time
log = open(os.environ.get("STAND_IN_LOG") or os.devnull, "a", buffering=1)
profile = next(a.split("=", 1)[1] for a in sys.argv if a.startswith("--user-data-dir="))
held = os.path.join(os.environ.get("TMPDIR") or "/tmp", "com.google.Chrome.standin%d" % os.getpid())
os.makedirs(held)
open(os.path.join(held, "SingletonSocket"), "w").close()
if os.environ.get("STAND_IN_TEMP") != "0":
    open(os.path.join(os.path.dirname(held), ".com.google.Chrome.standin%d" % os.getpid()), "w").close()
os.symlink("4242", os.path.join(held, "SingletonCookie"))
try:
    os.symlink(os.path.join(held, "SingletonSocket"), os.path.join(profile, "SingletonSocket"))
except OSError:
    pass
read, close = os.environ.get("STAND_IN_READ", ""), os.environ.get("STAND_IN_CLOSE", "answer")
answers = {} if os.environ.get("STAND_IN_TABS") == "0" else {
    "Target.createTarget": {"targetId": "T1"}, "Target.attachToTarget": {"sessionId": "S1"}, "Page.navigate": {"frameId": "F1"},
    "Page.createIsolatedWorld": {"executionContextId": 7}}
put = lambda obj: os.write(4, json.dumps(obj).encode() + b"\0")
buf, n = b"", 0
while True:
    chunk = os.read(3, 65536)
    if not chunk:
        log.write("eof\n")
        raise SystemExit(0)
    buf += chunk
    if read.startswith("deaf-at:") and ('"method": "%s"' % read[8:]).encode() in buf:
        log.write("deaf\n")
        time.sleep(3600)
    while b"\0" in buf:
        raw, buf = buf.split(b"\0", 1)
        msg = json.loads(raw)
        log.write(msg["method"] + "\n")
        if msg["method"] == "Browser.close" and close != "answer":
            if close == "slow":
                time.sleep(2)
                log.write("closed\n")
            if close != "never":
                raise SystemExit(0)
            continue
        put({"id": msg["id"], "result": answers.get(msg["method"], {})})
        if msg["method"] == "Page.navigate" and os.environ.get("STAND_IN_LOAD") == "1":
            put({"method": "Page.loadEventFired", "sessionId": "S1", "params": {}})
        n += 1
        if n == 1 and read == "one":
            raise SystemExit(0)
        if n == 1 and read == "deaf":
            log.write("deaf\n")
            time.sleep(3600)
        if n == 1 and read == "slow":
            time.sleep(1.5)
PY
  chmod +x "$1"
}

# launched: the stand-in was started as page-export.py starts a browser: over the DevTools pipe on about:blank, never a file: URL or the CLI's print or screenshot
launched() {
  grep -qx -- --remote-debugging-pipe "$FAKE_LOG" && [ "$(tail -n 1 "$FAKE_LOG")" = about:blank ] && ! grep -qE 'file:|--print-to-pdf|--screenshot' "$FAKE_LOG"
}

# listen <portfile> <countfile> [204]: a loopback listener for 90 s that writes its port, then its count of connections, answering each request 204 when asked; its pid in $lp
listen() {
  python3 -I - "$@" <<'PY' &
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
        c, _ = s.accept()
    except socket.timeout:
        continue
    n += 1
    put(sys.argv[2], str(n))
    if sys.argv[3:] == ["204"]:
        c.settimeout(2)
        try:
            c.recv(65536)
            c.sendall(b"HTTP/1.1 204 No Content\r\nContent-Length: 0\r\nConnection: close\r\n\r\n")
        except OSError:
            pass
    c.close()
PY
  lp=$!
  local i; for i in $(seq 100); do [ -s "$1" ] && return 0; sleep 0.1; done
  echo "FAIL: the listener did not start"; exit 1
}

# pdfis <file> <pages> <w> <h>: that many pages, every MediaBox within 1 pt of w x h; prints what it found
pdfis() { python3 -I - "$@" <<'PY'
import re, sys
d = open(sys.argv[1], "rb").read()
want, w, h = int(sys.argv[2]), float(sys.argv[3]), float(sys.argv[4])
n = len(re.findall(rb"/Type\s*/Page(?![a-zA-Z])", d))
boxes = [tuple(float(x) for x in b) for b in re.findall(rb"/MediaBox\s*\[\s*([-0-9.]+)\s+([-0-9.]+)\s+([-0-9.]+)\s+([-0-9.]+)\s*\]", d)]
print(n, "pages", *("%gx%g" % (b[2] - b[0], b[3] - b[1]) for b in boxes))
sys.exit(0 if n == want and n and boxes and all(abs(b[2] - b[0] - w) <= 1 and abs(b[3] - b[1] - h) <= 1 for b in boxes) else 1)
PY
}

# port8123: the pids of processes this harness started (their arguments name $tmp) that listen on port 8123; empty when none
port8123() {
  local pids; pids="$({ pgrep -f -- "$tmp"; pgrep -f -- "$(cd "$tmp" && pwd -P)"; } | sort -u)" || true
  [ -n "$pids" ] || return 0
  python3 -I - $pids <<'PY'
import os, subprocess, sys
pids = sys.argv[1:]
if not os.path.exists("/proc/net/tcp"):
    try:
        out = subprocess.run(["lsof", "-nP", "-a", "-p", ",".join(pids), "-iTCP:8123", "-sTCP:LISTEN", "-t"], capture_output=True, text=True).stdout
    except OSError:
        sys.exit("port8123: neither /proc nor lsof here, so a listener on 8123 cannot be looked for")
    print(" ".join(out.split()))
    sys.exit(0)
held = set()
for table in ("/proc/net/tcp", "/proc/net/tcp6"):
    try:
        rows = open(table).read().splitlines()[1:]
    except OSError:
        continue
    for row in rows:
        f = row.split()
        if f[3] == "0A" and int(f[1].rsplit(":", 1)[1], 16) == 8123:
            held.add("socket:[%s]" % f[9])
hits = set()
for pid in pids:
    try:
        fds = os.listdir("/proc/%s/fd" % pid)
    except OSError:
        continue
    for fd in fds:
        try:
            if os.readlink("/proc/%s/fd/%s" % (pid, fd)) in held:
                hits.add(pid)
        except OSError:
            pass
print(" ".join(sorted(hits)))
PY
}

# left: nothing is left in $tt and no serve.py runs on a folder under it
left() { [ -z "$(ls -A "$tt")" ] && ! pgrep -f "serve.py --docroot $tt/" >/dev/null; }
