#!/usr/bin/env bash
# Drives `dk check` (render-check.py, check.js in an isolated world, serve.py's /_checks) on fixture pages in a temp docroot: a clean page with no finding, widths x themes (the default five inside 60 s, a dark-only finding under dark labels, the 6-render refusal, a board light unless --themes asks), the raw page under its own policy (an opaque origin, its storage, an own folder's font and module, what the policy refuses, no content URL printed), a .tsx page compiled by a real esbuild when one is found (DESIGN_KIT_REQUIRE_TOOLS=1 fails without one), the stored result in the viewer's bar, one page per check tripping that check alone, a deck and a board whose stage is not overflow, E6 in both diff branches, an artifact's previous version that runs under the page's policy and reaches no listener of this machine, a live rebuild's vM+ stamp compared with vM, escaped JSON-only output, a page's replaced built-in, hostile metas, dialogs, downloads, WebRTC, a flood, caps, pruning, a server recorded as newer that has no check route, a browser killed for not closing (its singleton folder in TMPDIR removed), no browser of its own left running; through stand-in browsers, a second signal during close() and a first one during a close, a signal as the browser starts, a relative TMPDIR, a browser that stops reading, diagram-render's _stop on a reaped pid, a signal as the browser's launch returns, a send after a call whose deadline passed, and the three leftover() copies byte-identical; `dk check --site` (site-check.py) on a served fixture site, Chromium only: an overflow and a console error a crawl reaches (exit 1), the same through a root redirected to another origin (--pages too), a root redirected to another host (exit 2), a clean site (exit 0), the run's own limit (DESIGN_KIT_SITE_RUN_S) running out in Chromium and, through a stand-in node, in Firefox (its record kept, a TERM, a KILL 5 s later).
# Without a browser: the removed routes, /_checks, never-served findings, the stand-in cases and the vendored axe-core and mermaid hashes still run; the rest prints SKIP, or FAIL under DESIGN_KIT_REQUIRE_BROWSER=1. Misses: the LAN 404s without a network address; browsers other than Chromium; the page as its frame shows it (viewer.test.sh); an approved host's files; the 60 s bound itself (timed by hand); a real esbuild where none is installed (SKIP).
# Why, limits, history: rationale/derivations/plugin-design-kit.md § plugins/design-kit/scripts/__tests__/check.test.sh
set -euo pipefail
unset CLAUDE_PROJECT_DIR DESIGN_KIT_DIR DESIGN_KIT_OPEN DESIGN_KIT_OPENER
here="$(cd "$(dirname "$0")/.." && pwd)"
tmp="$(mktemp -d)"; port=$(( 20000 + RANDOM % 10000 ))
export XDG_CACHE_HOME="$tmp/.cache"
bgpids=""
trap 'cd /; for p in $bgpids $(cat "$tmp/site.pids" 2>/dev/null); do kill "$p" 2>/dev/null || true; done; pkill -KILL -f -- "--user-data-dir=$tmp/" 2>/dev/null || true; pkill -KILL -f -- "$tmp/stand-in" 2>/dev/null || true; bash "$here/preview.sh" --docroot "$tmp/dk" --stop >/dev/null 2>&1 || true; rm -rf "$tmp"' EXIT
DK="$tmp/dk"; mkdir -p "$DK/fx" "$tmp/tmpd"; cd "$tmp"
export DESIGN_KIT_PORT="$port" DESIGN_KIT_DIR="$DK" DESIGN_KIT_IGNORE=off TMPDIR="$tmp/tmpd"
dk() { bash "$here/dk.sh" "$@"; }
fail() { echo "FAIL: $*"; exit 1; }
. "$here/__tests__/export-lib.sh"

# the vendored axe-core is the published 4.14.0 file, unmodified, with its licences
vendor="$here/../vendor/axe-core"
[ "$(python3 -c 'import hashlib,sys;print(hashlib.sha256(open(sys.argv[1],"rb").read()).hexdigest())' "$vendor/axe.min.js")" = 20c09fe157a8a34a30e241aaa1fcdade657734f08ab379ecfbeb7d45cc46e878 ] \
  || fail "vendor/axe-core/axe.min.js is not axe-core 4.14.0 as published (sha256 differs)"
head -c 20 "$vendor/axe.min.js" | grep -q 'axe v4.14.0' && grep -q 'Mozilla Public License' "$vendor/LICENSE" && [ -s "$vendor/LICENSE-3RD-PARTY.txt" ] \
  && grep -q '^axe-core 4.14.0' "$vendor/VERSION" || fail "vendor/axe-core lacks its version banner, LICENSE, LICENSE-3RD-PARTY.txt or VERSION"
# the vendored mermaid.js is the published 12.4.0 browser build, unmodified, with its licence: the write-time render loads it and nothing else (spec resolutions 14, 39)
mvendor="$here/../vendor/mermaid"
[ "$(python3 -c 'import hashlib,sys;print(hashlib.sha256(open(sys.argv[1],"rb").read()).hexdigest())' "$mvendor/mermaid.min.js")" = c0891e4c0413d0710ad193b431d8cbbe9d031636e51c467d11daa4721ba22094 ] \
  || fail "the vendored mermaid.min.js is not mermaid 12.4.0 as published (sha256 differs)"
grep -q 'MIT' "$mvendor/LICENSE" && grep -qx 'mermaid 12.4.0 (npm), MIT, mermaid.min.js sha256 c0891e4c0413d0710ad193b431d8cbbe9d031636e51c467d11daa4721ba22094' "$mvendor/VERSION" \
  && [ "$(python3 -c 'import hashlib,sys;print(hashlib.sha256(open(sys.argv[1],"rb").read()).hexdigest())' "$mvendor/THIRD_PARTY_NOTICES")" = f02144da250c3edd48ec98363e65b5504d9d3470f6d18e830b20800b33f9b6d6 ] \
  || fail "vendor/mermaid lacks its LICENSE, VERSION or the package's THIRD_PARTY_NOTICES as published"
echo "ok: the vendored mermaid.min.js is mermaid 12.4.0 as published, with its LICENSE, THIRD_PARTY_NOTICES and VERSION"

page() { # page <name> <body> — a page that passes every check but what <body> adds
  printf '<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>%s</title></head><body><main><h1>Quarterly revenue</h1>%s</main></body></html>\n' "$1" "$2" > "$DK/fx/$1.html"
}
page clean '<p>Revenue grew 12% to 4.1 million euro in the third quarter, led by the Berlin office.</p><ul><li>Berlin: 1.9 million</li><li>Lisbon: 1.2 million</li><li>Krakow: 1.0 million</li></ul><table><thead><tr><th>Office</th><th>Revenue</th></tr></thead><tbody><tr><td>Berlin</td><td>1.9 m</td></tr></tbody></table><button type="button" style="padding:10px 16px">Download the report</button>'

# routes, before any browser: the check runs in an isolated world the runner injects, so no route serves it or takes its findings
bash "$here/preview.sh" --docroot "$DK" --port "$port" >/dev/null; sleep 0.3
B="http://127.0.0.1:$port"
c="$(curl -sL -o "$tmp/.resp" -w '%{http_code} %{url_effective}' -A 'Mozilla/5.0 HeadlessChrome/157' "$B/fx/clean.html?static=1&_check=r1.0")"
case "$c" in "200 $B/_c/"*".s/fx/clean.html?_check=r1.0") ;; *) fail "the raw page should be at its static content URL, got $c" ;; esac
! grep -q 'data-design-kit-check\|data-design-kit-reload' "$tmp/.resp" || fail "?_check= should inject nothing"
for s in /_check.js /_check-axe.js; do
  c="$(curl -s -o /dev/null -w '%{http_code}' "$B$s")"; [ "$c" = 404 ] || fail "$s should no longer be served, got $c"
done
c="$(curl -s -o /dev/null -w '%{http_code}' -X POST -H 'X-Design-Kit-Check: 1' -H 'Content-Type: application/json' \
  --data '{"run":"t1.0","page":"/fx/clean.html","width":375,"findings":[]}' "$B/_check")"
[ "$c" = 501 ] && [ ! -e "$DK/.checks/inbox.jsonl" ] || fail "POST /_check should be gone (501, nothing written), got $c"
# stored results and shots are never served: a dot folder, 404 to GET and HEAD, origin- and absolute-form
mkdir -p "$DK/.checks/shots/fx/clean.html"; printf 'PNG' > "$DK/.checks/shots/fx/clean.html/375.png"; echo '{"fx/clean.html":{"findings":7}}' > "$DK/.checks/results.json"
for probe in /.checks/results.json /.checks/shots/fx/clean.html/375.png /.checks/ /fx/.checks/results.json; do
  for t in "$probe" "http://x$probe" "http://x/$probe"; do
    c="$(curl -s -o "$tmp/.resp" -w '%{http_code}' --request-target "$t" "$B/")"; [ "$c" = 404 ] || fail "GET $t should be 404, got $c"
    grep -q 'findings\|PNG' "$tmp/.resp" && fail "GET $t leaked its content"
    c="$(curl -s -I -o /dev/null -w '%{http_code}' --request-target "$t" "$B/")"; [ "$c" = 404 ] || fail "HEAD $t should be 404, got $c"
  done
done
rm -rf "$DK/.checks/shots" "$DK/.checks/results.json"
[ "$(curl -s "$B/_checks?page=fx/clean.html" | python3 -c 'import json,sys;print(json.load(sys.stdin)["checked"])')" = False ] || fail "/_checks should say not checked before a check"
[ "$(curl -s -o /dev/null -w '%{http_code}' -H 'Host: attacker.example' "$B/_checks?page=fx/clean.html")" = 403 ] || fail "/_checks with a foreign Host should be 403"
# a check's writes do not reload open pages
python3 - "$here/serve.py" "$DK" <<'PY' || fail "writing under .checks/ moves the reload clock"
import importlib.util, os, sys, time
spec = importlib.util.spec_from_file_location("dkserve", sys.argv[1]); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
before = m._files_state(sys.argv[2]); later = time.time() + 60
p = os.path.join(sys.argv[2], ".checks", "results.json"); open(p, "w").write("{}"); os.utime(p, (later, later))
assert m._files_state(sys.argv[2]) == before
PY
rm -f "$DK/.checks/results.json"
lanip="$(python3 -c 'import socket
s=socket.socket(socket.AF_INET,socket.SOCK_DGRAM); s.connect(("192.0.2.1",9)); print(s.getsockname()[0])' 2>/dev/null || true)"
if [ -z "$lanip" ] || [ "${lanip#127.}" != "$lanip" ]; then echo "SKIP: no non-loopback address — the check routes were not asked from a LAN peer"
else
  bash "$here/preview.sh" --docroot "$DK" --port "$port" --lan >/dev/null; key="$(cat "$DK/.preview.key")"; L="http://$lanip:$port"
  [ "$(curl -s -o /dev/null -w '%{http_code}' -b "design_kit_key=$key" "$L/_checks?page=fx/clean.html")" = 403 ] || fail "/_checks from a LAN peer should be 403"
  bash "$here/preview.sh" --docroot "$DK" --stop >/dev/null; bash "$here/preview.sh" --docroot "$DK" --port "$port" >/dev/null
fi

# argument errors exit 2 before any browser is looked for
for args in "fx/nope.html" "../etc/passwd" ".checks/results.json" "fx/clean.html --widths 10" "fx/clean.html --widths a,b" "--widths 375" "fx/clean.html --widths 375,768,1280,1440 --themes light,dark" "fx/clean.html --themes blue"; do
  set +e; DESIGN_KIT_BROWSER=/nonexistent dk check $args >/dev/null 2>&1; rc=$?; set -e
  [ "$rc" = 2 ] || fail "dk check $args should exit 2, got $rc"
done
set +e; DESIGN_KIT_BROWSER=/nonexistent dk check fx/clean.html --widths 375,768,1280,1440 --themes light,dark >/dev/null 2>"$tmp/err"; set -e
grep -q '8 renders asked' "$tmp/err" || fail "8 renders should be refused naming the count: $(cat "$tmp/err")"
set +e; DESIGN_KIT_BROWSER=/nonexistent dk check fx/clean.html --themes blue >/dev/null 2>"$tmp/err"; set -e
grep -q -- '--themes takes light, dark or light,dark (got blue)' "$tmp/err" || fail "an unknown theme should be refused by name: $(cat "$tmp/err")"
set +e; out="$(DESIGN_KIT_BROWSER=/nonexistent dk check fx/clean.html 2>&1)"; rc=$?; set -e
[ "$rc" = 4 ] && case "$out" in *"not checked"*) true ;; *) false ;; esac || fail "dk check with no browser should say not checked and exit 4 (rc=$rc): $out"
case "$(dk check)" in "design-system: "*) ;; *) fail "dk check with no page lost its design-system line" ;; esac
# a browser that cannot be started leaves no profile behind
printf '#!/nonexistent/interpreter\n' > "$tmp/bad-browser"; chmod +x "$tmp/bad-browser"
set +e; out="$(DESIGN_KIT_BROWSER="$tmp/bad-browser" dk check fx/clean.html 2>&1)"; rc=$?; set -e
[ "$rc" = 4 ] && [ -z "$(ls -A "$tmp/tmpd")" ] || fail "a browser that cannot start: want exit 4 and no profile left, got $rc, $(ls -A "$tmp/tmpd"): $out"
# the sandbox hint only when the browser exited before answering, worded as a question for the user
printf '#!/bin/sh\nexit 1\n' > "$tmp/dies"; chmod +x "$tmp/dies"
cat > "$tmp/answers-once" <<'PY'
#!/usr/bin/env python3
import json, os
buf = b""
while b"\0" not in buf:
    chunk = os.read(3, 65536)
    if not chunk:
        raise SystemExit(0)
    buf += chunk
msg = json.loads(buf.split(b"\0")[0])
os.write(4, json.dumps({"id": msg["id"], "result": {"targetId": "T1"}}).encode() + b"\0")
PY
chmod +x "$tmp/answers-once"
set +e; out="$(DESIGN_KIT_BROWSER="$tmp/dies" dk check fx/clean.html 2>&1)"; rc=$?; set -e
[ "$rc" = 4 ] && case "$out" in *"ask the user"*DESIGN_KIT_BROWSER_NO_SANDBOX=1*) true ;; *) false ;; esac || fail "a browser that never answered: want exit 4 and a question for the user, got $rc: $out"
set +e; out="$(DESIGN_KIT_BROWSER="$tmp/answers-once" dk check fx/clean.html 2>&1)"; rc=$?; set -e
[ "$rc" = 4 ] && case "$out" in *NO_SANDBOX*) false ;; *) true ;; esac || fail "a browser that answered, then failed: want exit 4 and no sandbox hint, got $rc: $out"
[ -z "$(ls -A "$tmp/tmpd")" ] || fail "a failed browser left a profile: $(ls -A "$tmp/tmpd")"

# The browser's end under signals and stopped pipes, through export-lib.sh's devtools_stand_in, which needs no Chrome: a stand-in
# its driver killed never writes "eof" to its log, one the driver left behind does once the driver is gone.
devtools_stand_in "$tmp/stand-in"
# standins: the stand-ins still running, found by path; standin_clear: kills them and removes their folders and profiles
standins() { pgrep -f -- "$tmp/stand-in" || true; }
standin_clear() { pkill -KILL -f -- "$tmp/stand-in" 2>/dev/null || true; rm -rf "$tmp"/tmpd/com.google.Chrome.standin* "$tmp"/tmpd/dk-check-* "$tmp"/reltmp; }
# in_close <case>: the harness's "sent" fell before the stand-in's "closed": the signal reached the driver while its close() waited on the browser
in_close() { awk '/^sent$/ && !s { s = NR } /^closed$/ && !c { c = NR } END { exit !(s && c && s < c) }' "$tmp/si.log" || fail "$1: the signal did not land during close() (the log's sent and closed: $(grep -nx 'sent\|closed' "$tmp/si.log" | tr '\n' ' '))"; }

# a second signal while close() runs: the first TERM ends the run, an INT lands while the browser takes 2 s to close; the close
# still waits for it, removes the profile and the singleton folder, and the exit is 4 with no traceback
: > "$tmp/si.log"
STAND_IN_LOG="$tmp/si.log" STAND_IN_CLOSE=slow DESIGN_KIT_BROWSER="$tmp/stand-in" python3 "$here/render-check.py" --docroot "$DK" fx/clean.html --widths 390 >/dev/null 2>"$tmp/si.err" & drv=$!
for _ in $(seq 100); do grep -qx Page.navigate "$tmp/si.log" && break; sleep 0.1; done
grep -qx Page.navigate "$tmp/si.log" || { kill -KILL "$drv" 2>/dev/null; standin_clear; fail "a second signal during close(): setup: the job's Page.navigate never reached the stand-in in 10 s"; }
kill -TERM "$drv" 2>/dev/null || true
for _ in $(seq 100); do grep -qx Browser.close "$tmp/si.log" && break; sleep 0.05; done
grep -qx Browser.close "$tmp/si.log" && kill -INT "$drv" 2>/dev/null && echo sent >> "$tmp/si.log" || { kill -KILL "$drv" 2>/dev/null; standin_clear; fail "a second signal during close(): setup: no Browser.close in 5 s after the TERM, or the driver had already ended, so no INT reached the close"; }
set +e; wait "$drv"; rc=$?; set -e
left="$(ls -A "$tmp/tmpd")"; alive="$(standins)"; standin_clear
in_close "a second signal during close()"
[ "$rc" = 4 ] && [ -z "$left" ] && [ -z "$alive" ] && ! grep -q Traceback "$tmp/si.err" \
  || fail "a second signal during close(): want exit 4, nothing left in TMPDIR, no stand-in running, no traceback; got $rc, [$left], [$alive]: $(head -5 "$tmp/si.err")"
echo "ok: a second signal while the browser closes does not cut the close short"

# the first signal while a run that failed by itself closes the browser: the close still ends, and only then the exit 4
: > "$tmp/si.log"
STAND_IN_LOG="$tmp/si.log" STAND_IN_CLOSE=slow STAND_IN_TABS=0 DESIGN_KIT_BROWSER="$tmp/stand-in" python3 "$here/render-check.py" --docroot "$DK" fx/clean.html --widths 390 >/dev/null 2>"$tmp/si.err" & drv=$!
for _ in $(seq 100); do grep -qx Browser.close "$tmp/si.log" && break; sleep 0.05; done
grep -qx Browser.close "$tmp/si.log" && kill -TERM "$drv" 2>/dev/null && echo sent >> "$tmp/si.log" || { kill -KILL "$drv" 2>/dev/null; standin_clear; fail "a signal during a close no signal began: setup: no Browser.close in 5 s, or the driver had already ended"; }
set +e; wait "$drv"; rc=$?; set -e
left="$(ls -A "$tmp/tmpd")"; alive="$(standins)"; standin_clear
in_close "a signal during a close no signal began"
[ "$rc" = 4 ] && [ -z "$left" ] && [ -z "$alive" ] && ! grep -q Traceback "$tmp/si.err" \
  || fail "a signal during a close no signal began: want exit 4, nothing left in TMPDIR, no stand-in running, no traceback; got $rc, [$left], [$alive]: $(head -5 "$tmp/si.err")"
echo "ok: a signal while the browser closes waits for the close"

# signals the moment the browser starts, before the driver has named it (a sitecustomize sends them right after that Popen): the browser is killed, not orphaned.
# INT and TERM together wait in start()'s held block; both are handled before start()'s cleanup begins, so this passes with the once-only handler
# reverted too: that handler's own window (a second signal between the first one's raise and a close's held block) no case can time
mkdir -p "$tmp/sitepy"
cat > "$tmp/sitepy/sitecustomize.py" <<'PY'
import os, signal, subprocess
_Popen = subprocess.Popen
class Popen(_Popen):
    def __init__(self, args, *a, **k):
        super().__init__(args, *a, **k)
        if any("--remote-debugging-pipe" in str(x) for x in args):
            for s in os.environ.get("SEND_SIGNALS", "TERM").split():
                os.kill(os.getpid(), getattr(signal, "SIG" + s))
subprocess.Popen = Popen
PY
for sigs in TERM "INT TERM"; do
  : > "$tmp/si.log"
  set +e; SEND_SIGNALS="$sigs" PYTHONPATH="$tmp/sitepy" STAND_IN_LOG="$tmp/si.log" DESIGN_KIT_BROWSER="$tmp/stand-in" python3 "$here/render-check.py" --docroot "$DK" fx/clean.html --widths 390 >/dev/null 2>"$tmp/si.err"; rc=$?; set -e
  for _ in $(seq 20); do [ -z "$(standins)" ] && break; sleep 0.1; done
  left="$(cd "$tmp/tmpd" && ls -d dk-check-* 2>/dev/null || true)"; alive="$(standins)"; eof="$(grep -c '^eof$' "$tmp/si.log" || true)"; standin_clear
  [ "$rc" = 4 ] && [ -z "$alive" ] && [ "$eof" = 0 ] && [ -z "$left" ] && ! grep -q Traceback "$tmp/si.err" \
    || fail "$sigs as the browser starts: want exit 4 and the browser killed (no stand-in running, none that read its pipe's end), no profile left; got $rc, [$alive], eof $eof, [$left]: $(head -5 "$tmp/si.err")"
done
echo "ok: a signal, or two, as the browser starts kills it"

# a signal just after the browser started, before render-check.py's main() holds it in a try (start() patched to send it as it returns): closed all the same
: > "$tmp/si.log"
set +e; STAND_IN_LOG="$tmp/si.log" DESIGN_KIT_BROWSER="$tmp/stand-in" python3 - "$here" "$DK" <<'PY' >/dev/null 2>"$tmp/si.err"
import importlib.util, os, signal, sys
spec = importlib.util.spec_from_file_location("rc", os.path.join(sys.argv[1], "render-check.py")); rc = importlib.util.module_from_spec(spec); spec.loader.exec_module(rc)
name = "start" if hasattr(rc.Chrome, "start") else "__init__"  # before start() existed, __init__ launched the browser
launch = getattr(rc.Chrome, name)
def launched(self, *a, **k):
    launch(self, *a, **k)
    os.kill(os.getpid(), signal.SIGTERM)
setattr(rc.Chrome, name, launched)
sys.exit(rc.main(["--docroot", sys.argv[2], "fx/clean.html", "--widths", "390"]))
PY
rc=$?; set -e
for _ in $(seq 20); do [ -z "$(standins)" ] && break; sleep 0.1; done
left="$(cd "$tmp/tmpd" && ls -d dk-check-* 2>/dev/null || true)"; alive="$(standins)"; eof="$(grep -c '^eof$' "$tmp/si.log" || true)"; standin_clear
[ "$rc" = 4 ] && [ -z "$alive" ] && [ "$eof" = 0 ] && [ -z "$left" ] \
  || fail "a signal as the browser's launch returns: want exit 4, the browser killed, no profile left; got $rc, [$alive], eof $eof, [$left]: $(head -5 "$tmp/si.err")"
echo "ok: a signal as the browser's launch returns is inside the close's try"

# a relative TMPDIR: the browser is given it absolute, so its singleton link is absolute and the folder goes once it has ended
mkdir -p "$tmp/reltmp"; : > "$tmp/si.log"
set +e; ( cd "$tmp" && TMPDIR=reltmp STAND_IN_LOG="$tmp/si.log" STAND_IN_READ=one DESIGN_KIT_BROWSER="$tmp/stand-in" python3 "$here/render-check.py" --docroot "$DK" fx/clean.html --widths 390 >/dev/null 2>"$tmp/si.err" ); rc=$?; set -e
left="$(ls -A "$tmp/reltmp")"; standin_clear
[ "$rc" = 4 ] && [ -z "$left" ] || fail "a relative TMPDIR: want exit 4 and nothing left in it, got $rc, [$left]: $(head -5 "$tmp/si.err")"
echo "ok: a relative TMPDIR leaves no singleton folder"
# a TMPDIR so deep that a socket in the profile would pass the 104 bytes macOS gives one: the browser gets that TMPDIR, absolute, and its singleton folder goes by the link
deep="deep-$(printf '%060d' 0)"; mkdir -p "$tmp/$deep"
for at in "$deep" "$tmp/$deep"; do
  : > "$tmp/si.log"
  set +e; ( cd "$tmp" && TMPDIR="$at" STAND_IN_TEMP=0 STAND_IN_LOG="$tmp/si.log" STAND_IN_READ=one DESIGN_KIT_BROWSER="$tmp/stand-in" python3 "$here/render-check.py" --docroot "$DK" fx/clean.html --widths 390 >/dev/null 2>"$tmp/si.err" ); rc=$?; set -e
  left="$(ls -A "$tmp/$deep")"; standin_clear
  [ "$rc" = 4 ] && [ -z "$left" ] || fail "a deep TMPDIR ($at): want exit 4 and nothing left in it, got $rc, [$left]: $(head -5 "$tmp/si.err")"
done
echo "ok: a TMPDIR too deep for a socket in the profile leaves no singleton folder"

# a browser that stops reading: a command larger than the pipe holds ends at its call's deadline, not never; and a send outside any call,
# after one whose deadline has passed, waits call_s for a browser that reads again 1.5 s later rather than give up at once
: > "$tmp/si.log"
set +e; STAND_IN_LOG="$tmp/si.log" STAND_IN_READ=deaf DESIGN_KIT_BROWSER="$tmp/stand-in" python3 - "$here" <<'PY' >"$tmp/si.err" 2>&1
import importlib.util, os, signal, sys, time
signal.alarm(20)  # a write with no deadline blocks for good: this ends the run instead (exit 142)
spec = importlib.util.spec_from_file_location("rc", os.path.join(sys.argv[1], "render-check.py")); rc = importlib.util.module_from_spec(spec); spec.loader.exec_module(rc)
ch = rc.Chrome(os.environ["DESIGN_KIT_BROWSER"], time.monotonic() + 60)
try:
    ch.call("Browser.getVersion")
    t0 = time.monotonic()
    try:
        ch.call("Runtime.evaluate", {"expression": "x" * 300000}, timeout=1)
        print("answered")
    except rc.Stalled:
        print("timed out after %.1f s" % (time.monotonic() - t0))
finally:
    ch.close(grace=1)
PY
rc=$?; set -e
alive="$(standins)"; left="$(ls -A "$tmp/tmpd")"; standin_clear
[ "$rc" = 0 ] || fail "a browser that stops reading: want the driver to end, got exit $rc (142: blocked until its 20 s alarm): $(cat "$tmp/si.err")"
python3 - "$tmp/si.err" <<'PY' || fail "a browser that stops reading: want one 'timed out after' line under 3 s: $(cat "$tmp/si.err")"
import re, sys
m = re.search(r"timed out after ([0-9.]+) s", open(sys.argv[1]).read())
sys.exit(0 if m and float(m.group(1)) < 3 else 1)
PY
[ -z "$alive" ] && [ -z "$left" ] || fail "a browser that stops reading: want it killed and TMPDIR empty after close(), got [$alive], [$left]"
: > "$tmp/si.log"
set +e; STAND_IN_LOG="$tmp/si.log" STAND_IN_READ=slow DESIGN_KIT_BROWSER="$tmp/stand-in" python3 - "$here" <<'PY' >"$tmp/si.err" 2>&1
import importlib.util, os, signal, sys, time
signal.alarm(20)
spec = importlib.util.spec_from_file_location("rc", os.path.join(sys.argv[1], "render-check.py")); rc = importlib.util.module_from_spec(spec); spec.loader.exec_module(rc)
ch = rc.Chrome(os.environ["DESIGN_KIT_BROWSER"], time.monotonic() + 60, call_s=5)
try:
    ch.call("Browser.getVersion")
    try:
        ch.call("Target.getTargets", timeout=0.3)  # unanswered: the stand-in reads again only 1.5 s after its first answer
    except TimeoutError:
        pass
    time.sleep(0.2)
    ch.send("Runtime.evaluate", {"expression": "x" * 300000})
    print("sent")
except rc.Stalled as exc:
    print("stalled: %s" % exc)
finally:
    ch.close(grace=1)
PY
rc=$?; set -e
alive="$(standins)"; standin_clear
[ "$rc" = 0 ] && grep -qx sent "$tmp/si.err" && [ -z "$alive" ] || fail "a send after a call whose deadline passed: want it to wait call_s and get through, got $rc, [$alive]: $(cat "$tmp/si.err")"
echo "ok: a write to a browser that stops reading ends at its deadline; one outside a call keeps to call_s"

# dk check with a browser that stops reading as axe-core (about 500 KB) is written: the browser failed, not checked (exit 4), never a finding against the page
: > "$tmp/si.log"
set +e; out="$(STAND_IN_LOG="$tmp/si.log" STAND_IN_READ=deaf-at:Runtime.evaluate STAND_IN_LOAD=1 DESIGN_KIT_BROWSER="$tmp/stand-in" python3 "$here/render-check.py" --docroot "$DK" fx/clean.html --widths 390 2>"$tmp/si.err")"; rc=$?; set -e
for _ in $(seq 20); do [ -z "$(standins)" ] && break; sleep 0.1; done
alive="$(standins)"; left="$(ls -A "$tmp/tmpd")"; eof="$(grep -c '^eof$' "$tmp/si.log" || true)"; standin_clear
[ "$rc" = 4 ] && grep -qx deaf "$tmp/si.log" && ! grep -qx Browser.close "$tmp/si.log" && case "$out" in *'"check": "E1.no-report"'*) false ;; *"the browser failed"*) true ;; *) false ;; esac \
  && [ -z "$alive" ] && [ "$eof" = 0 ] && [ -z "$left" ] \
  || fail "a browser that stops reading mid-check: want exit 4, 'the browser failed', no E1.no-report, no Browser.close after the cut command, the stand-in killed, TMPDIR empty; got $rc, [$alive], eof $eof, [$left]: $out $(head -3 "$tmp/si.err")"
echo "ok: a browser that stops reading mid-check is the browser's failure, not the page's"

# diagram-render's _stop, through Chrome.close(), never signals a reaped pid's group: here a group of the harness's own takes that pid, as the system could give it to another process
python3 - "$here" <<'PY' || fail "diagram-render's _stop signalled the group of a pid close() had already reaped"
import importlib.util, os, signal, subprocess, sys, tempfile, time
spec = importlib.util.spec_from_file_location("dr", os.path.join(sys.argv[1], "diagram-render.py")); dr = importlib.util.module_from_spec(spec); spec.loader.exec_module(dr)
victim = subprocess.Popen(["sleep", "30"], start_new_session=True)
reaped = subprocess.Popen(["true"]); reaped.wait(); reaped.pid = victim.pid
ch = dr.rc.Chrome.__new__(dr.rc.Chrome)  # its state after a browser that closed cleanly was reaped; its pipe is cut, so Browser.close is not sent
ch.proc, ch.profile, ch.cmd_w, ch.out_r, ch.closed, ch.broken, ch.until = reaped, tempfile.mkdtemp(prefix="dk-dr-"), None, None, False, True, None
ch.seq, ch.answered, ch.call_s, ch.deadline = 0, True, 1.0, time.monotonic() + 5
dr._stop(ch, True)
try:
    victim.wait(timeout=1)
    alive = False
except subprocess.TimeoutExpired:
    alive = True
victim.kill(); victim.wait()
sys.exit(0 if alive and not os.path.exists(ch.profile) else 1)
PY
echo "ok: diagram-render's _stop leaves a reaped pid's group alone"

# the three copies of Stalled, write_by(), browser_env() and leftover() stay byte-identical (ccm-work's preview.test.sh asks the same)
python3 - "$here/render-check.py" "$here/snapshot.sh" "$here/../../../plugins/taskmaster/scripts/preview-check.sh" <<'PY'
import os, re, sys
blocks = {}
for path in sys.argv[1:]:
    if not os.path.isfile(path):
        print("SKIP: %s is not beside this plugin (an installed copy): the shared block's parity is not checked" % path)
        sys.exit(0)
    m = re.search(r"^# Stalled, write_by\(\), browser_env\(\) and leftover\(\):.*\n(?:.*\n)*?def leftover\(profile\):\n(?:(?:    .*)?\n)+", open(path, encoding="utf-8").read(), re.M)
    blocks[path] = m.group(0).rstrip("\n") if m else None
if None in blocks.values() or len(set(blocks.values())) != 1:
    print("FAIL: the shared block's copies differ or one is missing: " + ", ".join("%s %s" % (os.path.basename(p), "missing" if b is None else "%d bytes" % len(b)) for p, b in blocks.items()))
    sys.exit(1)
print("ok: the three copies of Stalled, write_by(), browser_env() and leftover() are byte-identical")
PY

if ! bash "$here/board-export.sh" --which >/dev/null 2>&1; then
  [ "${DESIGN_KIT_REQUIRE_BROWSER:-}" != 1 ] || fail "no Chromium-family browser found"
  echo "SKIP: no Chromium-family browser — the render checks ran their no-browser path only"; echo "PASS check.test.sh"; exit 0
fi

# json_only <text>: every non-empty line is one JSON object
json_only() { printf '%s\n' "$1" | python3 -c '
import json, sys
for l in sys.stdin:
    if l.strip():
        assert isinstance(json.loads(l), dict), l'; }
# summary <text> <key>: that key of the summary line, as JSON
summary() { printf '%s\n' "$1" | python3 -c '
import json, sys
s = [json.loads(l) for l in sys.stdin if l.startswith("{\"summary\"")]
print(json.dumps(s[-1]["summary"][sys.argv[1]]))' "$2"; }
# notes <text> <kind>: "at|text" of each note of that kind
notes() { printf '%s\n' "$1" | python3 -c '
import json, sys
for l in sys.stdin:
    if l.startswith("{\"note\""):
        r = json.loads(l)
        if r["note"] == sys.argv[1]: print(r["at"] + "|" + r["text"])' "$2"; }
# found <text> <check>: "text|detail" of each finding with that id
found() { printf '%s\n' "$1" | python3 -c '
import json, sys
for l in sys.stdin:
    if l.startswith("{\"check\""):
        r = json.loads(l)
        if r["check"] == sys.argv[1]: print(r["text"] + "|" + r["detail"])' "$2"; }
# labels <text> <check>: the labels of each finding with that id, comma-joined
labels() { printf '%s\n' "$1" | python3 -I -c '
import json, sys
for l in sys.stdin:
    if l.startswith("{\"check\""):
        r = json.loads(l)
        if r["check"] == sys.argv[1]: print(",".join(r["labels"]))' "$2"; }
# expect <page> <exit> <lines "check widths"> [dk check args] — the findings dk check prints, exactly, and none of them naming a content URL
expect() {
  local name=$1 code=$2 lines=$3 rc got want; shift 3
  set +e; last="$(dk check "fx/$name.html" "$@" 2>"$tmp/err")"; rc=$?; set -e
  got="$(printf '%s\n' "$last" | python3 -c '
import json,sys
for l in sys.stdin:
    if l.startswith("{\"check\""): r = json.loads(l); print(r["check"], ",".join(map(str, r["widths"])))' | sort)"
  want="$(printf '%s\n' "$lines" | sed '/^$/d' | sort)"
  [ "$rc" = "$code" ] && [ "$got" = "$want" ] || { echo "FAIL: $name: wanted exit $code and [$want], got exit $rc and [$got]"; printf '%s\n' "$last" | head -20; head -5 "$tmp/err"; exit 1; }
  ! grep -q Traceback "$tmp/err" || fail "$name: a traceback on stderr: $(head -5 "$tmp/err")"
  case "$last" in */_c/*) fail "$name: a content URL was printed: $(printf '%s\n' "$last" | grep -m1 /_c/)" ;; esac
}
expect clean 0 ""
five='["390", "768", "1280", "390-dark", "1280-dark"]'
[ "$(summary "$last" at)" = "$five" ] && [ "$(summary "$last" checked)" = "$five" ] \
  && [ "$(summary "$last" pngs)" = '["390.png", "768.png", "1280.png", "390-dark.png", "1280-dark.png"]' ] \
  && [ "$(summary "$last" shots)" = "\"$DK/.checks/shots/fx/clean.html/\"" ] || fail "clean summary: $(printf '%s\n' "$last" | tail -n 1)"
secs="$(summary "$last" seconds)"
for l in 390 768 1280 390-dark 1280-dark; do
  w="${l%-dark}"
  [ "$(head -c 8 "$DK/.checks/shots/fx/clean.html/$l.png" | od -An -tx1 | tr -d ' \n')" = 89504e470d0a1a0a ] || fail "no $l PNG for the clean page"
  python3 -c 'import PIL' 2>/dev/null || continue
  [ "$(python3 -c 'from PIL import Image;import sys;print(Image.open(sys.argv[1]).size[0])' "$DK/.checks/shots/fx/clean.html/$l.png")" = "$w" ] || fail "the $l shot is not $w px wide"
done
python3 -c 'import json,sys; r=json.load(sys.stdin); assert r["checked"] and r["findings"] == 0 and r["widths"] == [390, 768, 1280] and not r["changed_since"], r' \
  <<<"$(curl -s "$B/_checks?page=fx/clean.html")" || fail "/_checks after a clean check: $(curl -s "$B/_checks?page=fx/clean.html")"
awk -v s="$secs" 'BEGIN { exit !(s < 60) }' || fail "the five default renders took $secs s"
echo "ok: the five default renders finish inside 60 s ($secs s)"
expect clean 0 "" --themes light
[ "$(summary "$last" at)" = '["390", "768", "1280"]' ] || fail "--themes light: $(printf '%s\n' "$last" | tail -n 1)"
expect clean 0 "" --themes light,dark
[ "$(summary "$last" at)" = '["390", "768", "1280", "390-dark", "768-dark", "1280-dark"]' ] || fail "--themes light,dark: $(printf '%s\n' "$last" | tail -n 1)"
expect clean 0 "" --themes dark --widths 375
[ "$(summary "$last" at)" = '["375-dark"]' ] || fail "--themes dark --widths 375: $(printf '%s\n' "$last" | tail -n 1)"
expect clean 0 "" --widths 375
[ "$(summary "$last" at)" = '["375"]' ] || fail "--widths 375: $(printf '%s\n' "$last" | tail -n 1)"
echo "ok: dk check renders widths x themes"

# the page is measured raw, at its static content URL, under its own policy: only there does this one hold an E4.todo
page raw '<p id="p">Berlin led the quarter.</p><script>if (self.origin === "null" && parent === self && /^\/_c\/[^\/]+\.s\/fx\/raw\.html$/.test(location.pathname)) document.querySelector("#p").textContent = "TODO: add Lisbon."</script>'
expect raw 1 "E4.todo 390,768,1280"
# the next two lose theirs once their storage kept what it was given, or their import ran and their font loaded
page storage '<p id="p">TODO</p><script>localStorage.setItem("tab", "2"); sessionStorage.setItem("tab", "3"); if (localStorage.getItem("tab") + sessionStorage.getItem("tab") === "23") document.querySelector("#p").textContent = "Tab 2 is open."</script>'
expect storage 0 ""
echo "ok: a localStorage page raises no finding"
own='a;b, c ü/index'; mkdir -p "$DK/fx/${own%/*}/sub" "$DK/fx/gone"
page "$own" '<style>@font-face { font-family: F; src: url(f.ttf) }</style><p id="p">TODO</p><script type="module" src="sub/m.js"></script>'
printf 'export const two = 2;\n' > "$DK/fx/${own%/*}/sub/n.js"
printf 'import { two } from "./n.js";\nconst [face] = await document.fonts.load("12px F");\nif (two === 2 && face.status === "loaded") document.querySelector("#p").textContent = "Berlin led the quarter.";\n' > "$DK/fx/${own%/*}/sub/m.js"
python3 -c 'import sys; sys.dont_write_bytecode = True; sys.path.insert(0, sys.argv[1]); import browser_lib; sys.stdout.buffer.write(browser_lib.FONT)' "$here/__tests__" > "$DK/fx/${own%/*}/f.ttf"
expect "$own" 0 ""
echo "ok: own-folder page loads its font and module"
esb="${DESIGN_KIT_ESBUILD:-$(command -v esbuild || true)}"
if [ -z "$esb" ] || [ ! -f "$esb" ] || [ ! -x "$esb" ]; then
  [ "${DESIGN_KIT_REQUIRE_TOOLS:-}" != 1 ] || fail "no esbuild found (DESIGN_KIT_ESBUILD or PATH) under DESIGN_KIT_REQUIRE_TOOLS=1"
  echo "SKIP: no esbuild — a page compiled by a real esbuild was not checked"
else
  mkdir -p "$tmp/tsx/src"; git -C "$tmp/tsx" init -q
  printf '%s\n' 'export function h(tag: string, props: Record<string, string> | null, ...kids: (Node | string)[]) { const el = document.createElement(tag); for (const [k, v] of Object.entries(props || {})) el.setAttribute(k, v); el.append(...kids); return el; }' > "$tmp/tsx/src/h.ts"
  printf '%s\n' 'export const msg = "Lorem ipsum dolor sit amet.";' > "$tmp/tsx/src/msg.ts"
  printf '%s\n' 'main { border-top: 4px solid #2456a4 }' > "$tmp/tsx/src/style.css"
  printf '%s\n' '<svg xmlns="http://www.w3.org/2000/svg" width="8" height="8" viewBox="0 0 8 8"><circle cx="4" cy="4" r="4" fill="#2456a4"/></svg>' > "$tmp/tsx/src/dot.svg"
  cat > "$tmp/tsx/src/app.tsx" <<'TSX'
// title: Compiled page
/** @jsx h */
import { h } from "./h";
import { msg } from "./msg";
import "./style.css";
import dot from "./dot.svg";
document.getElementById("root")!.append(<h1>Quarterly revenue</h1>, <p>{msg}</p>, <img src={dot} alt="" width="8" height="8" />);
TSX
  DESIGN_KIT_ESBUILD="$esb" python3 "$here/artifact-bundle.py" "$tmp/tsx/src/app.tsx" --name tsxpage --out-dir "$DK/fx" >/dev/null 2>"$tmp/err" \
    || fail "a .tsx page did not bundle with the esbuild at $esb: $(head -5 "$tmp/err")"
  python3 -I - "$DK/fx/tsxpage.html" <<'PY' || fail "a .tsx page compiled by a real esbuild: want one script, its CSS in a style, its SVG as a data URL and no import left"
import re, sys
page = open(sys.argv[1], encoding="utf-8").read()
assert len(re.findall(r"<script", page, re.I)) == 1, page
assert any("border-top: 4px solid #2456a4" in s for s in re.findall(r"<style>(.*?)</style>", page, re.S)), page
assert "data:image/svg+xml" in page and 'from "./msg"' not in page, page
PY
  expect tsxpage 1 "E4.lorem 390,768,1280"
  echo "ok: a .tsx page compiled by a real esbuild ships one script, its CSS as a style and its SVG as a data URL, and dk check sees its mounted text"
fi
page gone/index '<p>Revenue by office.</p><img src="missing-chart.png" alt="Revenue chart" width="200" height="100">'
expect gone/index 1 "E1.resource 390,768,1280"
case "$(found "$last" E1.resource)" in "HTTP 404 /fx/gone/missing-chart.png|"*) ;; *) fail "a file missing from an own folder: $(found "$last" E1.resource)" ;; esac
sed 's|<title>|<link rel="icon" href="../favicon.ico"><title>|' "$DK/fx/clean.html" > "$DK/fx/favicon.html"
expect favicon 0 ""

page e1-image '<p>Revenue by office.</p><img src="missing-chart.png" alt="Revenue chart" width="200" height="100">'
expect e1-image 1 "E1.resource 390,768,1280"
case "$(found "$last" E1.resource)" in "/fx/missing-chart.png|"*) ;; *) fail "a file the policy refuses: $(found "$last" E1.resource)" ;; esac
page e1-console '<p>Revenue by office.</p><script>console.error("chart failed to load")</script>'
expect e1-console 1 "E1.console 390,768,1280"
page e1-exception '<p>Revenue by office.</p>
<script>null.render()</script>'
expect e1-exception 1 "E1.exception 390,768,1280"
case "$(found "$last" E1.exception)" in *"|uncaught, at /fx/e1-exception.html:2") ;; *) fail "an exception's place in the file: $(found "$last" E1.exception)" ;; esac
page e1-external '<p>Revenue by office.</p><img src="https://example.com/logo.png" alt="Company logo" width="40" height="40">'
expect e1-external 1 "E1.external 390,768,1280"
# a refused fetch reaches the log alone, and is thrown from inside the client
page e1-fetch '<p>Revenue by office.</p>
<script>fetch("https://example.com/totals.json#q3"); fetch("totals.json").catch(() => {})</script>'
expect e1-fetch 1 "E1.exception 390,768,1280
E1.external 390,768,1280
E1.resource 390,768,1280"
case "$(found "$last" E1.external) $(found "$last" E1.resource) $(found "$last" E1.exception)" in "https://example.com/totals.json|"*" /fx/totals.json|failed to load: blocked (connect-src) "*"|uncaught, at /fx/e1-fetch.html:2") ;;
  *) fail "what a refused fetch reads as: $last" ;; esac
page e1-many "<p>Revenue by office.</p>$(for i in 1 2 3 4 5 6; do printf '<img src="https://example.com/%s.png" alt="Office %s" width="40" height="40">' $i $i; done)"
expect e1-many 1 "$(for i in 1 2 3 4 5 6; do echo "E1.external 375"; done)" --widths 375
[ "$(summary "$last" dropped)" = 0 ] || fail "six refused images, each told by the network and the log: $(summary "$last" dropped) findings dropped"
page e1-popup '<p>Revenue by office.</p><script>window.open("https://example.com/")</script>'
expect e1-popup 1 "E1.console 390,768,1280"
python3 - "$here" "$B" "fx/$own.html" fx/e1-external.html <<'PY' || fail "the stored result does not show in the bar"
import json, os, sys
from urllib.parse import quote
here, base, clean, one = sys.argv[1:]
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.join(here, "__tests__"))
import browser_lib
bad = False
with browser_lib.browser(60) as b:
    for page, want in ((clean, "Checked, 0 problems"), (one, "Checked, 1 problem")):
        tab = browser_lib.visit(b, base + "/" + quote(page))
        got = tab.wait("document.body.dataset.page === %s && document.querySelector('#chip').textContent" % json.dumps(page), 10)
        if got != want:
            print("FAIL: the bar of %s says %r, not %r" % (page, got, want))
            bad = True
sys.exit(bad)
PY
echo "ok: the stored result shows in the bar"
printf '<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Blank</title></head><body><main></main></body></html>\n' > "$DK/fx/e1-blank.html"
expect e1-blank 1 "E1.blank 390,768,1280"
page e2-overflow '<p>Report file: <code>quarterly_revenue_by_office_and_region_2026_q3_final_v2.pdf</code></p>'
expect e2-overflow 1 "E2.overflow 390"
page e2-clipped '<div style="height:48px;overflow:hidden;max-width:300px"><p>This summary paragraph is far longer than the card it sits in, so its last lines are cut off at the bottom edge at every width.</p></div>'
expect e2-clipped 1 "E2.clipped 390,768,1280"
page e2-overlap '<p>Revenue grew 12% this quarter.</p><p style="margin-top:-2.2em">Costs fell 3% over the same months.</p>'
expect e2-overlap 1 "E2.overlap 390,768,1280"
page e2-target '<p>Revenue by office.</p><div><button type="button" aria-label="Previous office" style="width:16px;height:16px;padding:0;border:1px solid #333">&lt;</button><button type="button" aria-label="Next office" style="width:16px;height:16px;padding:0;border:1px solid #333">&gt;</button></div>'
expect e2-target 1 "E2.target 390,768,1280
E2.target 390,768,1280"
printf '<!doctype html><html lang="en"><head><meta charset="utf-8"><title>No viewport</title></head><body><main><h1>Quarterly revenue</h1><p>Revenue grew 12%%.</p></main></body></html>\n' > "$DK/fx/e2-viewport.html"
expect e2-viewport 1 "E2.viewport 390"
page e3-contrast '<p style="color:#9a9a9a;background:#b0b0b0">Net margin held at 18 percent.</p>'
expect e3-contrast 1 "E3.color-contrast 390,768,1280"
[ "$(labels "$last" E3.color-contrast)" = 390,768,1280,390-dark,1280-dark ] || fail "a contrast finding in both schemes should name all five labels: $(labels "$last" E3.color-contrast)"
page dark-only '<style>@media (prefers-color-scheme: dark) { p.m { color: #7a7a7a; background: #6e6e6e } }</style><p class="m">Net margin held at 18 percent.</p>'
expect dark-only 1 "E3.color-contrast 390,1280"
[ "$(labels "$last" E3.color-contrast)" = 390-dark,1280-dark ] || fail "a dark-only finding should name the dark labels only: $(labels "$last" E3.color-contrast)"
expect dark-only 0 "" --themes light
echo "ok: a dark-only finding is reported under the dark labels only"
page e4-lorem '<p>Lorem ipsum dolor sit amet, consectetur adipiscing elit.</p>'
expect e4-lorem 1 "E4.lorem 390,768,1280"
page e4-repeat '<ul><li>Acme Corp: renewal due in March</li><li>Acme Corp: renewal due in March</li><li>Acme Corp: renewal due in March</li></ul>'
expect e4-repeat 1 "E4.repeat 390,768,1280"
page e4-todo '<p>TODO: add the churn numbers before Friday.</p>'
expect e4-todo 1 "E4.todo 390,768,1280"
page e4-placeholder '<p>Your company name here</p>'
expect e4-placeholder 1 "E4.placeholder 390,768,1280"
page e4-generic '<div><div>Item 1</div><div>Item 2</div><div>Item 3</div></div>'
expect e4-generic 1 "E4.generic 390,768,1280"
page e4-empty '<table><thead><tr><th>Office</th><th>Revenue</th></tr></thead><tbody></tbody></table>'
expect e4-empty 1 "E4.empty 390,768,1280"

# what fits is not reported: a one-line ellipsis that fits, an off-canvas drawer, a fixed bar over scrolling text, ordinary copy, code
page m12-ellipsis '<p>Revenue grew 12% this quarter.</p><h3 style="font-family:system-ui,sans-serif;font-size:24px;line-height:1.2;overflow:hidden;text-overflow:ellipsis;white-space:nowrap">Short title</h3>'
expect m12-ellipsis 0 ""
page m13-drawer '<p>Revenue grew 12% this quarter.</p><aside style="position:fixed;top:0;right:0;width:300px;height:100vh;background:#fff;transform:translateX(100%)"><nav><a href="#a">Accounts</a> <a href="#b">Billing</a></nav><p>Signed in as Dana Whitfield</p></aside>'
expect m13-drawer 0 ""
long=""; for i in $(seq 1 40); do long="$long<p>Office $i reported revenue of $((i * 37)) thousand euro, up from last quarter on stronger renewals.</p>"; done
page m14-bar "$long<div style=\"position:fixed;left:0;right:0;bottom:0;padding:12px;background:#fff;border-top:1px solid #333\">We use one cookie to remember your theme.</div>"
expect m14-bar 0 ""
page m15-copy '<p>Track your order here</p><p>Insert your card here</p><pre><code>- // TODO: remove the legacy export
+ exportCsv(rows)</code></pre>'
expect m15-copy 0 ""

# the page's own script: a replaced Math.max, a dialog — neither is the check's result
page m1-max '<p>Revenue by office.</p><script>Math.max = () => "tall"</script>'
expect m1-max 0 ""
page m6-alert '<p>Revenue by office.</p><script>alert("Quarterly totals are in"); confirm("Show them?")</script>'
s="$(date +%s)"; expect m6-alert 0 "" --widths 375
[ $(( $(date +%s) - s )) -le 6 ] || fail "a dialog held the check for $(( $(date +%s) - s )) s"
# few elements, many text nodes: the text-node cap is said too
python3 -c 'print("<p>" + "".join("Harbor Freight ledger %d. <!---->" % i for i in range(5600)) + "</p>")' > "$tmp/textnodes.html"
page m14-textnodes "$(cat "$tmp/textnodes.html")"
set +e; out="$(dk check fx/m14-textnodes.html --widths 1280 2>/dev/null)"; set -e
case "$(notes "$out" capped)" in *"text nodes"*) ;; *) fail "a page of 5600 text nodes did not say its text checks were cut: $(printf '%s\n' "$out" | tail -n 2)" ;; esac
# a flood of console errors is capped in count and length, and says how many were dropped
page m5-flood '<p>Revenue by office.</p><script>for (let i = 0; i < 300; i++) console.error("row " + i + " failed: " + "x".repeat(4000))</script>'
set +e; out="$(dk check fx/m5-flood.html --widths 375 2>/dev/null)"; set -e
[ "$(printf '%s\n' "$out" | grep -c '"check": "E1.console"')" -le 10 ] && [ "$(printf '%s\n' "$out" | awk '{ if (length($0) > n) n = length($0) } END { print n + 0 }')" -le 1200 ] \
  && [ -n "$(notes "$out" dropped)" ] || fail "a console flood: $(printf '%s\n' "$out" | grep -c '"check": "E1.console"') lines, longest $(printf '%s\n' "$out" | awk '{ if (length($0) > n) n = length($0) } END { print n + 0 }'), dropped [$(notes "$out" dropped)]"
# a huge page is walked to a cap, and says so
python3 -c 'import sys;print("".join("<p>Ledger line %d: Harbor Freight paid %d euro on account %d.</p>" % (i, 100 + i, 4000 + i) for i in range(6000)))' > "$tmp/rows.html"
page m14-huge "$(cat "$tmp/rows.html")"
set +e; out="$(dk check fx/m14-huge.html --widths 375 2>/dev/null)"; set -e
[ -n "$(notes "$out" capped)" ] || fail "a 6000-paragraph page did not say it was capped: $(printf '%s\n' "$out" | tail -n 3)"

# page-originated text is printed escaped, and every line is one JSON object
cat > "$DK/fx/escape.html" <<'H'
<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Escape</title></head><body><main><h1>Quarterly revenue</h1><script>console.error("\x1b[2Jforged\u202eline\n{\"check\":\"E0\"}")</script></main></body></html>
H
set +e; out="$(dk check fx/escape.html 2>/dev/null)"; rc=$?; set -e
[ "$rc" = 1 ] || fail "the escape fixture should exit 1, got $rc"
printf '%s' "$out" | LC_ALL=C grep -q "$(printf '\033')" && fail "an ESC reached the output raw"
printf '%s' "$out" | grep -q "$(printf '\342\200\256')" && fail "a U+202E reached the output raw"
case "$out" in *'\u001b[2Jforged\u202eline'*) ;; *) fail "the console text was not printed escaped: $out" ;; esac
[ "$(printf '%s\n' "$out" | grep -c '^{"check"')" = 1 ] || fail "a newline in page text made a second finding line: $out"
json_only "$out" || fail "a line dk check printed is not one JSON object: $out"

# hostile metas: a board's sizes and ids are bounded, a version slug cannot leave .versions/
cat > "$DK/fx/m2-board.html" <<H
<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Board</title>
<meta name="design-kit-board" content="1:99999999x800"><meta name="design-kit-board" content="$(printf '9%.0s' $(seq 1 300)):375x812"></head><body><main><h1>Revenue</h1><p>Berlin led the quarter.</p></main></body></html>
H
set +e; out="$(dk check fx/m2-board.html 2>&1)"; rc=$?; set -e
[ "$rc" = 0 ] && [ "$(summary "$out" at)" = '["artboard-1"]' ] || fail "a board with a huge width and a 300-digit id: want exit 0, artboard-1 only, got $rc: $out"
mkdir -p "$DK/outside"; page m3-src '<p>Churn fell to 2.1 percent.</p>'; cp "$DK/fx/m3-src.html" "$DK/outside/v1.html"
sed 's|<title>|<meta name="design-kit-artifact" content="../../outside v2"><title>|' "$DK/fx/m3-src.html" > "$DK/fx/m3.html"
set +e; out="$(dk check fx/m3.html --widths 1280 2>&1)"; set -e
case "$(notes "$out" change)" in "1280 px|nothing to compare"*) ;; *) fail "a version slug climbing out of .versions/ was followed: $(notes "$out" change)" ;; esac
# past the eighth artboard and the sixtieth slide, a note names what was not checked
metas=""; for n in $(seq 1 9); do metas="$metas<meta name=\"design-kit-board\" content=\"$n:375x400\">"; done
printf '<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Nine</title>%s</head><body><main><h1>Revenue</h1><p>Berlin led the quarter.</p></main></body></html>\n' "$metas" > "$DK/fx/l4-board.html"
set +e; out="$(dk check fx/l4-board.html 2>&1)"; set -e
case "$(notes "$out" "not checked")" in *"artboard 9|"*) ;; *) fail "the ninth artboard was dropped silently: $(notes "$out" "not checked")" ;; esac
slides=""; for n in $(seq 1 62); do slides="$slides<section class=\"slide\"><h2>Point $n</h2><p>Berlin led quarter $n on renewals.</p></section>"; done
printf '<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><meta name="generator" content="design-kit slides"><title>Long deck</title><style>.slide{display:none}.slide.current{display:block}</style></head><body><main class="deck">%s</main></body></html>\n' "$slides" > "$DK/fx/l4-deck.html"
set +e; out="$(dk check fx/l4-deck.html --widths 1280 2>&1)"; set -e
case "$(notes "$out" capped)" in *"slides 61-62"*) ;; *) fail "slides past the sixtieth were dropped silently: $(notes "$out" capped)" ;; esac

# nothing leaves the machine: a download is refused, WebRTC sends no UDP
page m7-download '<p>Revenue by office.</p><script>addEventListener("load", () => { const a = document.createElement("a"); a.href = URL.createObjectURL(new Blob(["planted by the page"], {type: "text/plain"})); a.download = "dk-planted.txt"; document.body.appendChild(a); a.click(); })</script>'
mkdir -p "$tmp/home"
HOME="$tmp/home" XDG_CONFIG_HOME="$tmp/home/.config" dk check fx/m7-download.html --widths 375 >/dev/null 2>&1 || true
sleep 1; [ -z "$(find "$tmp/home" -name 'dk-planted*')" ] || fail "a page-started download was saved: $(find "$tmp/home" -name 'dk-planted*')"
uport="$(python3 -c 'import socket;s=socket.socket(socket.AF_INET,socket.SOCK_DGRAM);s.bind(("127.0.0.1",0));print(s.getsockname()[1])')"
page l13-rtc "<p>Revenue by office.</p><script>const pc = new RTCPeerConnection({iceServers: [{urls: 'stun:127.0.0.1:$uport'}]}); pc.createDataChannel('x'); pc.createOffer().then(o => pc.setLocalDescription(o));</script>"
python3 -c '
import socket, sys
s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); s.bind(("127.0.0.1", int(sys.argv[1]))); s.settimeout(8)
n = 0
try:
    while True:
        s.recvfrom(2048); n += 1
except socket.timeout:
    pass
open(sys.argv[2], "w").write(str(n))' "$uport" "$tmp/udp.count" &
upid=$!; sleep 0.3
dk check fx/l13-rtc.html --widths 375 >/dev/null 2>&1 || true
wait "$upid"; [ "$(cat "$tmp/udp.count")" = 0 ] || fail "WebRTC: $(cat "$tmp/udp.count") UDP packet(s) reached a STUN address the page named"
# the sandbox switched off is said
set +e; DESIGN_KIT_BROWSER_NO_SANDBOX=1 dk check fx/clean.html --widths 375 >/dev/null 2>"$tmp/err"; set -e
grep -q 'sandbox is off' "$tmp/err" || fail "DESIGN_KIT_BROWSER_NO_SANDBOX=1 was not said: $(cat "$tmp/err")"
# the artifact shell's status pills hold 4.5:1 in its dark scheme too
python3 - "$here/../../../skills/artifact/assets/page-shell.html" "$DK/fx/n1-dark.html" <<'PY'
import sys
s = open(sys.argv[1], encoding="utf-8").read()
assert "@media (prefers-color-scheme: dark)" in s
body = ('<h1>Invoices</h1><p><span class="pill ok">Paid</span> <span class="pill warn">Due Friday</span> <span class="pill bad">Overdue</span></p>'
        '<div class="card"><p><span class="pill ok">Paid</span> <span class="pill warn">Due Friday</span> <span class="pill bad">Overdue</span></p></div>')
s = s.replace("@media (prefers-color-scheme: dark)", "@media all").replace("<!-- SLOT: title -->", "Invoices").replace("<!-- SLOT: body -->", body)
open(sys.argv[2], "w", encoding="utf-8").write(s)
PY
expect n1-dark 0 "" --widths 375

# a page edited while it is checked reads as changed since: the stored mtime is the checked bytes'
page l2-edit '<p>Revenue by office.</p><script>{ const t = Date.now(); while (Date.now() - t < 1500); }</script>'
dk check fx/l2-edit.html >/dev/null 2>&1 &
cpid=$!; sleep 1.2; printf '<!-- edited during the check -->\n' >> "$DK/fx/l2-edit.html"; wait "$cpid" || true
[ "$(curl -s "$B/_checks?page=fx/l2-edit.html" | python3 -c 'import json,sys;print(json.load(sys.stdin).get("changed_since"))')" = True ] \
  || fail "a page edited during its check reads as unchanged: $(curl -s "$B/_checks?page=fx/l2-edit.html")"
# a deleted page's shots and result go at the next run
page l9-gone '<p>Revenue by office.</p>'
dk check fx/l9-gone.html --widths 375 >/dev/null 2>&1 || true
[ -d "$DK/.checks/shots/fx/l9-gone.html" ] || fail "no shots folder for fx/l9-gone.html"
rm "$DK/fx/l9-gone.html"; dk check fx/clean.html --widths 375 >/dev/null 2>&1 || true
[ ! -e "$DK/.checks/shots/fx/l9-gone.html" ] && ! grep -q 'l9-gone' "$DK/.checks/results.json" || fail "a deleted page's shots or result were kept"
# .checks as a symlink: refused, nothing written through it, exit 4 (never a traceback, never 1)
mv "$DK/.checks" "$tmp/real-checks"; mkdir "$tmp/elsewhere"; ln -s "$tmp/elsewhere" "$DK/.checks"
set +e; out="$(dk check fx/clean.html --widths 375 2>&1)"; rc=$?; set -e
[ "$rc" = 4 ] && [ -z "$(ls -A "$tmp/elsewhere")" ] && case "$out" in *Traceback*) false ;; *) true ;; esac || fail "a symlinked .checks: want exit 4, nothing written, got $rc: $out"
rm "$DK/.checks"; mv "$tmp/real-checks" "$DK/.checks"

# E6: a change since the last check, both diff branches; an unchanged file says so
page e6 '<p>Revenue grew 12% to 4.1 million euro.</p>'
dk check fx/e6.html >/dev/null 2>&1 || true
page e6 '<p>Revenue grew 12% to 4.1 million euro.</p><p style="margin-top:200px;font-size:40px">A new closing line.</p>'
out="$(dk check fx/e6.html 2>&1 || true)"
if python3 -c 'import PIL' 2>/dev/null; then
  case "$(notes "$out" change)" in "1280 px|vs the last check ("*"): "*"% of pixels changed, inside x "*", y "*) ;; *) fail "E6 after an edit: $out" ;; esac
else echo "SKIP: no Pillow — E6's ratio and box were not measured"; fi
page e6 '<p>Revenue grew 12% to 4.1 million euro.</p><p style="margin-top:200px;font-size:40px">Another closing line.</p>'
mkdir -p "$tmp/nopil"; printf 'raise ImportError("stubbed by check.test.sh")\n' > "$tmp/nopil/PIL.py"
out="$(PYTHONPATH="$tmp/nopil" dk check fx/e6.html 2>&1 || true)"
case "$(notes "$out" change)" in "1280 px|vs the last check ("*"): changed (no diff engine: install Pillow for how much and where)") ;; *) fail "E6 without Pillow: $out" ;; esac
out="$(dk check fx/e6.html 2>&1 || true)"
case "$(notes "$out" change)" in "1280 px|the file is byte-identical to the last check's"*) ;; *) fail "E6 on an unchanged file: $out" ;; esac
# an artifact checked for the first time compares with its previous bundled version
mkdir -p "$tmp/src"; printf '<h1>Churn</h1><p>Churn fell to 2.1 percent.</p>\n' > "$tmp/src/churn.html"
python3 "$here/artifact-bundle.py" "$tmp/src/churn.html" --out-dir "$DK/artifacts" >/dev/null
printf '<h1>Churn</h1><p>Churn fell to 2.1 percent.</p><p>Retention rose to 97.9 percent.</p>\n' > "$tmp/src/churn.html"
python3 "$here/artifact-bundle.py" "$tmp/src/churn.html" --out-dir "$DK/artifacts" >/dev/null
out="$(dk check artifacts/churn.html 2>&1 || true)"
case "$(notes "$out" change)" in "1280 px|vs v1 (.versions/): "*) ;; *) fail "E6 on a v2 artifact should compare with v1: $out" ;; esac
printf '<h1>Churn</h1><p>Churn fell to 2.1 percent.</p>\n' > "$tmp/src/livestamp.html"
python3 "$here/artifact-bundle.py" "$tmp/src/livestamp.html" --out-dir "$DK/artifacts" >/dev/null
printf '<h1>Churn</h1><p>Churn fell to 2.1 percent.</p><p>Retention rose to 97.9 percent.</p>\n' > "$tmp/src/livestamp.html"
python3 "$here/artifact-bundle.py" "$tmp/src/livestamp.html" --out-dir "$DK/artifacts" --live >/dev/null
grep -q 'content="livestamp v1+ ' "$DK/artifacts/livestamp.html" || fail "a live rebuild after v1 should be stamped v1+: $(grep -o 'design-kit-artifact"[^>]*' "$DK/artifacts/livestamp.html")"
out="$(dk check artifacts/livestamp.html --widths 1280 2>&1 || true)"
case "$(notes "$out" change)" in "1280 px|vs v1 (.versions/): "*) ;; *) fail "a live rebuild stamped v1+ should compare with v1: $(notes "$out" change)" ;; esac
printf '<h1>Churn</h1><p>Churn fell to 2.1 percent.</p>\n' > "$tmp/src/livezero.html"
python3 "$here/artifact-bundle.py" "$tmp/src/livezero.html" --out-dir "$DK/artifacts" --live >/dev/null
grep -q 'content="livezero v0+ ' "$DK/artifacts/livezero.html" || fail "a live rebuild before any version should be stamped v0+: $(grep -o 'design-kit-artifact"[^>]*' "$DK/artifacts/livezero.html")"
out="$(dk check artifacts/livezero.html --widths 1280 2>&1 || true)"
case "$(notes "$out" change)" in "1280 px|nothing to compare"*) ;; *) fail "a page stamped v0+ has no version to compare with: $(notes "$out" change)" ;; esac
echo "ok: a live rebuild stamped vM+ compares with vM"

# that version's script runs, under the page's policy, and reaches nothing: not even a connection to a listener of this machine, and no file saved
cat > "$tmp/listen.py" <<'PY'
import os, socket, sys
s = socket.socket(); s.bind(("127.0.0.1", 0)); s.listen(50)
with open(sys.argv[1] + ".new", "w") as fh: fh.write(str(s.getsockname()[1]))
os.rename(sys.argv[1] + ".new", sys.argv[1])
with open(sys.argv[2], "wb", buffering=0) as log:
    while True:
        c, _ = s.accept(); c.settimeout(0.5)
        try: data = c.recv(200)
        except OSError: data = b""
        log.write(b"%r\n" % data.split(b"\r\n")[0]); c.close()
PY
python3 "$tmp/listen.py" "$tmp/lport" "$tmp/reached" & lpid=$!; bgpids="$bgpids $lpid"
for _ in $(seq 50); do [ -s "$tmp/lport" ] && break; sleep 0.1; done
at="127.0.0.1:$(cat "$tmp/lport")"
cat > "$tmp/src/reaches.html" <<H
<h1>Churn</h1><p id="p"></p><script>
const at = 'http://$at/', told = self.origin === 'null' && location.pathname.endsWith('.s/artifacts/reaches.html'), go = (f) => { try { f(); } catch (e) { } };
go(() => fetch(at + 'post', { method: 'POST', mode: 'no-cors', body: 'x' }).catch(() => {}));
go(() => navigator.sendBeacon(at + 'beacon', 'x'));
go(() => new WebSocket('ws://$at/ws'));
go(() => { new Image().src = at + 'img'; });
go(() => { const f = document.createElement('form'); f.method = 'POST'; f.action = at + 'form'; f.target = 'f'; document.body.append(f); f.submit(); });
for (const [tag, set] of [['iframe', { src: at + 'frame', name: 'f', hidden: true }], ['link', { rel: 'preconnect', href: at }], ['link', { rel: 'prefetch', href: at + 'pre' }]]) go(() => document.body.append(Object.assign(document.createElement(tag), set)));
go(() => { const pc = new RTCPeerConnection({ iceServers: [{ urls: 'turn:$at?transport=tcp', username: 'u', credential: 'c' }] }); pc.createDataChannel('x'); pc.createOffer().then((o) => pc.setLocalDescription(o)); });
go(() => Object.assign(document.createElement('a'), { href: URL.createObjectURL(new Blob(['x'])), download: 'dk-planted.txt' }).click());
localStorage.setItem('said', told ? 'Churn fell to 2.1 percent.' : 'not under its policy');
document.querySelector('#p').textContent = localStorage.getItem('said');
</script>
H
printf '<h1>Churn</h1><p>Churn fell.</p><script>location.href = "http://%s/leaves"</script>\n' "$at" > "$tmp/src/leaves.html"
for n in reaches leaves; do
  python3 "$here/artifact-bundle.py" "$tmp/src/$n.html" --out-dir "$DK/artifacts" >/dev/null
  printf '<h1>Churn</h1><p id="p">Churn fell to 2.1 percent.</p>\n' > "$tmp/src/$n.html"
  python3 "$here/artifact-bundle.py" "$tmp/src/$n.html" --out-dir "$DK/artifacts" >/dev/null
  out="$(HOME="$tmp/home" XDG_CONFIG_HOME="$tmp/home/.config" dk check "artifacts/$n.html" --widths 1280 2>&1 || true)"
  case "$n:$(notes "$out" change)" in "leaves:1280 px|"*v1*) ;; "reaches:1280 px|vs v1 (.versions/): no pixel changed" | "reaches:1280 px|vs v1 (.versions/): same pixels ("*) ;;
    *) fail "a version drawn by its script, under the page's policy, should look like the next one: $(notes "$out" change)" ;; esac
done
sleep 1; kill "$lpid"
[ ! -s "$tmp/reached" ] || fail "a previous version reached a service of this machine: $(tr '\n' ' ' < "$tmp/reached")"
[ -z "$(find "$tmp/home" -name 'dk-planted*')" ] || fail "a previous version saved a file: $(find "$tmp/home" -name 'dk-planted*')"
echo "ok: a previous version reaches nothing"

# a deck and a board: the designed stage is not overflow; a slide past the first is measured too
printf '# Revenue review\nThird quarter\n\n## Where it grew\n- Berlin led with 1.9 million\n- Lisbon followed\n\n## What comes next\n- Hire two engineers in Lisbon\n' > "$tmp/deck.md"
deck="$(python3 "$here/deck-build.py" "$tmp/deck.md" --out "$DK/decks/review.html" 2>&1 | sed -n 's/^deck-build: \([^ ]*\.html\).*/\1/p' | tail -1)"
[ -f "$deck" ] || fail "deck-build wrote no deck"
out="$(dk check "$deck" 2>&1 || true)"
printf '%s\n' "$out" | grep -q '"check": "E2\.' && fail "a clean deck drew an E2 finding: $out"
python3 - "$deck" <<'PY'
import re, sys
p = sys.argv[1]; s = open(p, encoding="utf-8").read()
long = "".join("<li>Point %d of a list far too long for one slide to hold</li>" % i for i in range(30))
assert "<li>Hire two engineers in Lisbon" in s
open(p, "w", encoding="utf-8").write(s.replace("<li>Hire two engineers in Lisbon", "<li>Hire two engineers in Lisbon</li>" + long, 1))
PY
out="$(dk check "$deck" 2>&1 || true)"
printf '%s\n' "$out" | grep -q '"check": "E2.clipped"' || fail "text cut off on the third slide was not found: $out"
cat > "$tmp/board.json" <<'J'
{"title":"Revenue board","brief":"b","boards":[{"title":"A","tradeoff":"t","body":"<div class=\"dk-pad\"><h1>Revenue</h1><p>Berlin led the quarter.</p></div>"},{"title":"B","tradeoff":"t","body":"<div class=\"dk-pad\"><h1>Revenue</h1><p>Berlin led the quarter.</p></div>"}]}
J
board="$(python3 "$here/board-build.py" "$tmp/board.json" --out "$DK/boards/revenue.html" --device phone 2>/dev/null | tail -1)"
[ -f "$board" ] || fail "board-build wrote no board"
out="$(dk check "$board" --widths 1280 2>&1 || true)"
printf '%s\n' "$out" | grep -q '"check": "E2\.\(overflow\|wide\)"' && fail "a board's fixed-size stage was reported as overflow: $out"
[ "$(summary "$out" at)" = '["artboard-1", "artboard-2"]' ] || fail "a board should be checked per artboard: $(printf '%s\n' "$out" | tail -n 1)"
printf '%s\n' "$out" | grep -q '"check": "E4.identical"' || fail "two artboards that render the same were not reported: $out"
out="$(dk check "$board" --themes dark 2>&1 || true)"
[ "$(summary "$out" at)" = '["artboard-1-dark", "artboard-2-dark"]' ] || fail "a board with --themes dark: $(printf '%s\n' "$out" | tail -n 1)"
out="$(dk check "$board" --themes light,dark 2>&1 || true)"
[ "$(summary "$out" at)" = '["artboard-1", "artboard-2", "artboard-1-dark", "artboard-2-dark"]' ] && [ "$(printf '%s\n' "$out" | grep -c '"check": "E4.identical"')" = 1 ] \
  && case "$(found "$out" E4.identical)" in "artboards 1 and 2 render the same|"*) true ;; *) false ;; esac \
  && [ "$(labels "$out" E4.identical)" = artboard-2,artboard-2-dark ] || fail "a board in both themes: one E4.identical, artboards 1 and 2, under artboard-2 and artboard-2-dark: $out"

# a page with no </body> is still checked; a page that never finishes loading is one finding, the other widths are skipped, and the browser goes
printf '<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Open</title></head><main><h1>Quarterly revenue</h1><p>Lorem ipsum dolor sit amet.</p></main>' > "$DK/fx/no-body.html"
expect no-body 1 "E4.lorem 390,768,1280"
page hang '<script>for (;;) {}</script>'
s="$(date +%s)"; expect hang 1 "E1.no-report 390"
case "$(notes "$last" "not checked")" in *"768 px|skipped: at 390 px the page did not finish loading"*) ;; *) fail "the widths after a hung one should be skipped, saying why: $last" ;; esac
[ $(( $(date +%s) - s )) -le 20 ] || fail "a hung page took $(( $(date +%s) - s )) s; the other widths should not each wait it out"

# a browser that does not close in time is killed by group, and what it keeps in its TMPDIR, the folder of its singleton socket and its temp files, goes with its profile.
# The wrapper adds --enable-logging=stderr: the page's console line in the profile's browser-stderr says the job's tab is open, so the kill path holds its Target.closeTarget (5 s); a cold browser may take START_S (30 s) to get there.
real="$(bash "$here/board-export.sh" --which)"
printf '#!/bin/sh\nexec "%s" --enable-logging=stderr "$@"\n' "$real" > "$tmp/logging-browser"; chmod +x "$tmp/logging-browser"
page killed '<script>console.log("dk-killed-page"); for (;;) {}</script>'
DESIGN_KIT_BROWSER="$tmp/logging-browser" python3 "$here/render-check.py" --docroot "$DK" fx/killed.html --widths 390 >/dev/null 2>&1 & drv=$!
seen=0; for _ in $(seq 600); do grep -q dk-killed-page "$tmp"/tmpd/dk-check-*/browser-stderr 2>/dev/null && { seen=1; break; }; sleep 0.1; done
if [ "$seen" = 0 ]; then
  kill -TERM "$drv" 2>/dev/null || true; wait "$drv" || true; pkill -KILL -f -- "--user-data-dir=$tmp/tmpd/dk-check-" 2>/dev/null || true
  fail "killed: the page's console line never reached the profile's browser-stderr in 60 s"
fi
link="$(readlink "$tmp"/tmpd/dk-check-*/SingletonSocket 2>/dev/null || true)"; lock="$(readlink "$tmp"/tmpd/dk-check-*/SingletonLock 2>/dev/null || true)"; main="${lock##*-}"
# the browser writes its own pid into SingletonLock; it is stopped only when that process holds this run's profile
case "$(ps -ww -o args= -p "${main:-0}" 2>/dev/null)" in *"--user-data-dir=$tmp/tmpd/dk-check-"*) kill -STOP "$main" ;; *) main="" ;; esac
t0="$(python3 -c 'import time; print(time.monotonic())')"; kill -TERM "$drv" 2>/dev/null || true; wait "$drv" || true
took="$(python3 -c 'import sys, time; print(int((time.monotonic() - float(sys.argv[1])) * 1000))' "$t0")"
for _ in $(seq 20); do pgrep -f -- "--user-data-dir=$tmp/tmpd/dk-check-" >/dev/null || break; sleep 0.1; done
running="$(pgrep -f -- "--user-data-dir=$tmp/tmpd/dk-check-" || true)"; left="$(ls -A "$tmp/tmpd")"; gone=0; [ -n "$link" ] && [ ! -e "${link%/*}" ] && gone=1
# cleaned before any fail, which exits: a stopped browser would outlive the harness
pkill -KILL -f -- "--user-data-dir=$tmp/tmpd/dk-check-" 2>/dev/null || true; case "$link" in "$tmp"/tmpd/*/SingletonSocket) rm -rf "${link%/*}" ;; esac
[ -n "$main" ] && [ "$took" -ge 19500 ] && [ "$took" -lt 30000 ] \
  || fail "killed: the kill path: the driver ended $took ms after the TERM (want 19500 to 29999: the tab's closeTarget 5 s, Browser.close 5 s, then the 10 s wait); browser pid '$main'"
[ -z "$running" ] || fail "killed: a browser is still running: $running"
[ "$gone" = 1 ] && [ -z "$left" ] || fail "killed: its singleton folder: link '$link', left behind in TMPDIR: $left"

# dk check --site: a crawl from the index reaches both defect pages of a served site and names both (exit 1), a sheet per page; a clean site exits 0
site_page() { # site_page <dir> <file> <title> <body>
  printf '<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><link rel="icon" href="data:,"><title>%s</title></head><body><nav><a href="index.html">Home</a> <a href="plans.html">Plans</a> <a href="status.html#feed">Status</a></nav><main><h1>%s</h1>%s</main></body></html>\n' "$3" "$3" "$4" > "$1/$2"
}
site_serve() { # site_serve <dir>: serves it on a free loopback port, whose URL it prints
  local p; p="$(python3 -c 'import socket; s = socket.socket(); s.bind(("127.0.0.1", 0)); print(s.getsockname()[1])')"
  python3 -m http.server --bind 127.0.0.1 "$p" --directory "$1" >/dev/null 2>&1 & echo "$!" >> "$tmp/site.pids"  # called in $(…): bgpids would not reach the trap
  for _ in $(seq 50); do curl -s -o /dev/null "http://127.0.0.1:$p/" && break; sleep 0.1; done
  echo "http://127.0.0.1:$p/"
}
site_moved() { # site_moved <url>: a loopback server answering every request with a 301 to the same path on <url>, whose URL it prints
  local p; p="$(python3 -c 'import socket; s = socket.socket(); s.bind(("127.0.0.1", 0)); print(s.getsockname()[1])')"
  python3 -c 'import http.server, sys
class H(http.server.BaseHTTPRequestHandler):
    def do_GET(s): s.send_response(301); s.send_header("Location", sys.argv[2].rstrip("/") + s.path); s.end_headers()
    do_HEAD = do_GET
    def log_message(s, *a): pass
http.server.ThreadingHTTPServer(("127.0.0.1", int(sys.argv[1])), H).serve_forever()' "$p" "$1" >/dev/null 2>&1 & echo "$!" >> "$tmp/site.pids"
  for _ in $(seq 50); do curl -s -o /dev/null "http://127.0.0.1:$p/" && break; sleep 0.1; done
  echo "http://127.0.0.1:$p/"
}
# No Playwright from NODE_PATH or a node_modules above the working folder: Firefox or WebKit would add their labels to every line below.
site_check() { (cd "$tmp/site-cwd" && NODE_PATH= bash "$here/dk.sh" check --site "$@"); }
mkdir -p "$tmp/site-bad" "$tmp/site-clean" "$tmp/site-cwd"
for d in site-bad site-clean; do site_page "$tmp/$d" index.html 'Harbour docks' '<p>Book a dock for the season.</p>'; done
site_page "$tmp/site-bad" plans.html Plans '<div class="tiers" style="width:1100px">Three plans side by side.</div>'
site_page "$tmp/site-bad" status.html Status '<p id="feed">All systems normal.</p><script>console.error("status feed failed")</script>'
site_page "$tmp/site-clean" plans.html Plans '<p>Three plans, one below the other.</p>'
site_page "$tmp/site-clean" status.html Status '<p id="feed">All systems normal.</p>'
url="$(site_serve "$tmp/site-bad")"
set +e; out="$(site_check "$url" --widths 390,1280 --out "$tmp/site-out-bad" 2>&1)"; rc=$?; set -e
[ "$rc" = 1 ] && grep -q '^FAIL /plans.html overflow \[390\]: scrolls sideways .*div.tiers' <<<"$out" \
  && grep -qx 'FAIL /status.html console \[390,1280\]: status feed failed' <<<"$out" && [ "$(grep -c '^FAIL' <<<"$out")" = 2 ] \
  || fail "site: want exit 1 naming the overflow at 390 px on /plans.html and the console error on /status.html, and nothing else; got exit $rc: $out"
for s in index index.html plans.html status.html; do [ -s "$tmp/site-out-bad/$s.png" ] || fail "site: no contact sheet $s.png in $(ls "$tmp/site-out-bad")"; done
[ -s "$tmp/site-out-bad/report.json" ] || fail "site: no report.json"
# a root that redirects to another origin (http to https, bare to www) is crawled where it lands, and the summary says so
moved="$(site_moved "$url")"
set +e; out="$(site_check "$moved" --widths 390 --out "$tmp/site-out-moved" 2>&1)"; rc=$?; set -e
[ "$rc" = 1 ] && grep -qF "note: $moved redirects to $url, so the crawl runs on ${url%/}" <<<"$out" && grep -q '^FAIL /plans.html overflow \[390\]: ' <<<"$out" \
  && grep -qx 'FAIL /status.html console \[390\]: status feed failed' <<<"$out" \
  || fail "site: a root redirecting to another origin: want the crawl on the origin it lands on (exit 1, both failures, a note); got exit $rc: $out"
# --pages through that root are measured on the origin it lands on
set +e; out="$(site_check "$moved" --pages /plans.html --widths 390 --out "$tmp/site-out-moved-pages" 2>&1)"; rc=$?; set -e
[ "$rc" = 1 ] && python3 -c 'import json, sys; sys.exit([p["url"] for p in json.load(open(sys.argv[1]))["pages"]] != [sys.argv[2]])' "$tmp/site-out-moved-pages/report.json" "${url}plans.html" \
  || fail "site: --pages through a redirected root: want exit 1 and the one page at ${url}plans.html in report.json; got exit $rc: $out, pages $(grep '"url"' "$tmp/site-out-moved-pages/report.json" 2>/dev/null | tr -d ' ')"
# a root that redirects to another host (a sign-in page, another site) is not crawled there: exit 2, naming the host, nothing written
other="$(site_moved "http://localhost:${url#http://127.0.0.1:}")"
set +e; out="$(site_check "$other" --widths 390 --out "$tmp/site-out-host" 2>&1)"; rc=$?; set -e
[ "$rc" = 2 ] && grep -qF "redirects to http://localhost:${url#http://127.0.0.1:}, another host (localhost)" <<<"$out" && [ ! -e "$tmp/site-out-host" ] \
  || fail "site: a root redirecting to another host: want exit 2 naming localhost and no output folder; got exit $rc: $out"
url="$(site_serve "$tmp/site-clean")"
set +e; out="$(site_check "$url" --widths 390,1280 --out "$tmp/site-out-clean" 2>&1)"; rc=$?; set -e
[ "$rc" = 0 ] && ! grep -q '^FAIL' <<<"$out" || fail "site: a clean site should exit 0 with no FAIL line; got exit $rc: $out"
# The run's own limit, through DESIGN_KIT_SITE_RUN_S and a stand-in node: --which finds Firefox; --run prints one record for the first page, logs the TERM it outlives, and loops.
sn="$tmp/stand-in-node"; mkdir -p "$sn"
cat > "$sn/node" <<'SH'
#!/usr/bin/env bash
[ "$2" = --which ] && { echo '{"engines": ["firefox"], "missing": []}'; exit 0; }
python3 -c 'import json, os, sys; s = json.load(open(sys.argv[1])); print(json.dumps({"engine": "firefox", "url": s["pages"][0], "width": s["widths"][0], **({} if os.environ.get("STAND_IN_OK") else {"error": "the stand-in record"})}))' "$3"
echo "$$" > "${0%/*}/pid"
trap 'python3 -c "import time; print(time.time())" > "${0%/*}/term"' TERM
while :; do sleep 0.1; done
SH
chmod +x "$sn/node"
# a limit that runs out while Chromium scrolls a tall page: the run's limit is named, and Firefox, which runs after Chromium, is said to be unchecked
site_page "$tmp/site-clean" tall.html Tall '<div style="height:200000px">A long page.</div>'
set +e; out="$(PATH="$sn:$PATH" DESIGN_KIT_SITE_RUN_S=4 site_check "$url" --pages /tall.html --widths 390 --out "$tmp/site-out-limit" 2>&1)"; rc=$?; set -e
[ "$rc" = 2 ] && grep -qxF "note: the run's 4 s limit ran out; what was measured before is reported" <<<"$out" \
  && grep -qxF "note: firefox not checked: it runs after Chromium, which the limit stopped" <<<"$out" && [ ! -e "$sn/pid" ] \
  || fail "site: a run whose limit runs out in Chromium: want exit 2, the run's 4 s limit named, firefox unchecked and never started; got exit $rc: $out"
# a limit that runs out while Firefox runs: the record printed before it is kept, a note says so, and the stand-in is TERMed, then KILLed 5 s later
engines_limit() {
  rm -f "$sn/pid" "$sn/term"
  PATH="$sn:$PATH" DESIGN_KIT_SITE_RUN_S=15 site_check "$url" --pages / --widths 390 --out "$tmp/$1" >"$tmp/$1.out" 2>&1 & drv=$!
  for _ in $(seq 300); do [ -s "$sn/pid" ] && break; sleep 0.1; done
  spid="$(cat "$sn/pid" 2>/dev/null || true)"; gone=0
  for _ in $(seq 600); do { [ -n "$spid" ] && kill -0 "$spid" 2>/dev/null; } || { gone="$(python3 -c 'import time; print(time.time())')"; break; }; sleep 0.05; done
  set +e; wait "$drv"; rc=$?; set -e
  out="$(cat "$tmp/$1.out")"; left="$(pgrep -f -- "$sn/node" || true)"
  took="$(python3 -c 'import sys; print(int((float(sys.argv[2]) - float(sys.argv[1])) * 1000))' "$(cat "$sn/term" 2>/dev/null || echo 0)" "$gone")"
}
engines_limit site-out-engines
[ "$rc" = 1 ] && grep -qx 'FAIL / load \[firefox 390\]: the stand-in record' <<<"$out" \
  && grep -qxF "note: firefox stopped at the run's 15 s limit: what it measured before it is reported" <<<"$out" \
  && grep -qxF "note: no sheet for /: the 15 s limit ran out" <<<"$out" \
  && [ -s "$sn/term" ] && [ "$took" -ge 4500 ] && [ "$took" -le 7000 ] && [ -z "$left" ] \
  || fail "site: a Firefox run past the run's limit: want exit 1 with its record kept, a note, a TERM, then the stand-in gone 4500 to 7000 ms later (got $took ms, left: [$left]); got exit $rc: $out"
# the same limit with nothing failing in what was kept: the run was cut short, so it is exit 2, not a pass
STAND_IN_OK=1 engines_limit site-out-engines-ok
[ "$rc" = 2 ] && ! grep -q '^FAIL' <<<"$out" && grep -qxF "note: firefox stopped at the run's 15 s limit: what it measured before it is reported" <<<"$out" \
  || fail "site: a Firefox run cut by the run's limit with no failure kept: want exit 2 and no FAIL line; got exit $rc: $out"
echo "ok: dk check --site found the overflow and the console error a crawl reaches, followed a root redirected to another origin, --pages included, refused one redirected to another host, passed a clean site, and kept to its own limit"

# a server recorded as newer is kept, and this one answers no check route: the check needs none
bash "$here/preview.sh" --docroot "$DK" --stop >/dev/null
mkdir -p "$tmp/old"
cat > "$tmp/old/serve.py" <<'PY'
import argparse, functools, http.server
ap = argparse.ArgumentParser(); ap.add_argument("--docroot"); ap.add_argument("--port", type=int); a = ap.parse_args()
http.server.ThreadingHTTPServer(("127.0.0.1", a.port), functools.partial(http.server.SimpleHTTPRequestHandler, directory=a.docroot)).serve_forever()
PY
abs="$(cd "$DK" && pwd -P)"
python3 "$tmp/old/serve.py" --docroot "$abs" --port "$port" >/dev/null 2>&1 &
bgpids="$bgpids $!"; echo "$!" > "$DK/.preview.pid"; echo "$! 999999999" > "$DK/.preview.ver"; echo "http://127.0.0.1:$port/" > "$DK/.preview.url"
for _ in $(seq 1 50); do curl -s -o /dev/null "$B/fx/clean.html" && break; sleep 0.1; done
expect clean 0 "" --widths 375
kill -0 "$!" 2>/dev/null || fail "the launcher replaced a server recorded as newer"
kill $bgpids 2>/dev/null || true; rm -f "$DK/.preview.pid" "$DK/.preview.url" "$DK/.preview.ver"

sleep 0.5
pgrep -f -- "--user-data-dir=$tmp/tmpd/dk-check-" >/dev/null 2>&1 && fail "a browser from dk check is still running: $(pgrep -af -- "--user-data-dir=$tmp/tmpd/dk-check-" | head -3)"
[ -z "$(ls -A "$tmp/tmpd")" ] || fail "a profile was left in TMPDIR: $(ls -A "$tmp/tmpd")"
echo "PASS check.test.sh"
