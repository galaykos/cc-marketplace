#!/usr/bin/env bash
# Drives scripts/preview-feedback.sh against temp docroots and a live serve.py: list (unread, --all, escaping), wait (a row posted during the wait ends it; a posted pick's pass and look; a pick repeated after its hand-out; timeout; the 15-minute lease; print before mark; parse only on a change), reply (atomic rewrite, one line, bad args), posts racing rewrites, shot (exit 4 on stderr without a browser; a stand-in browser for the URL, sandbox, profile, time limit and failure, and for the row's look in that URL: palette, style, type and the scheme field, else the theme's last word, a name with URL syntax in it kept one value, a refused name, a number and a cut theme left out, a row from before the look fields; with a real one, a PNG of the row's viewport size over http and from the file, the paper colour beside the outline under the row's palette, under the first and under one the page lacks, the header on the PNG's first row with frame A's whole outline below it at 1280 by 800, 900 by 700, 640 by 480 and 375 by 800, frame C's at 375 by 800, the top edge alone of an element taller than the room under the header, and the look the shell applies from that URL: all four kinds, over a look authored on the html tag, and none without static=1 on the live page, read in the viewer's frame; every ?static=1 URL is the page alone after serve.py's 303).
# Misses: whether the outline sits on the noted element and not on another (its edges are found below the header, not matched to the selector); an element inside a frame content that scrolls by itself, a page that scrolls sideways, ?_outline= without static=1 and a browser whose capture does not resize the window (none is shot here); a blank band the colour of the header's paper; a style, type or scheme in the PNG itself (read off the html tag); a look row shot from the file; a browser that is found but cannot start; the shell's own controls (nothing is clicked here); the viewer's bar (rows here are posted with curl; viewer.test.sh drives the bar); a page's local image or font in a shot, which the static policy refuses. With no Chromium-family browser the real-browser cases print SKIP, and fail under PREVIEW_REQUIRE_BROWSER=1, as a missing python3 or curl does.
# Why, limits, history: rationale/derivations/plugin-taskmaster.md § plugins/taskmaster/scripts/__tests__/preview-feedback.test.sh
set -u
here="$(cd "$(dirname "$0")" && pwd)"
R="$here/../preview-feedback.sh"
SERVE="$here/../../../../skills/visual-decisions/assets/serve.py"
SHELL_HTML="$here/../../../../skills/visual-decisions/assets/shell.html"
pass=0; fail=0
ok() { pass=$((pass+1)); }
bad() { echo "FAIL $1: $2"; fail=$((fail+1)); }

if ! command -v python3 >/dev/null 2>&1 || ! command -v curl >/dev/null 2>&1; then
  echo "SKIP: python3 or curl not found"
  echo "preview-feedback.sh tests: 0 passed, 0 failed"
  [ "${PREVIEW_REQUIRE_BROWSER:-}" = 1 ] && exit 1
  exit 0
fi

T="$(mktemp -d)"
pids=""
cleanup() {
  for d in live look; do [ -d "$T/$d" ] && bash "$here/../preview.sh" --docroot "$T/$d" --stop >/dev/null 2>&1; done
  for p in $pids; do kill "$p" 2>/dev/null; done
  for p in $pids; do wait "$p" 2>/dev/null; done
  rm -rf "$T"
}
trap cleanup EXIT

free_port() { python3 -c 'import socket;s=socket.socket();s.bind(("127.0.0.1",0));print(s.getsockname()[1]);s.close()'; }
# Every start below names its own --port; this keeps a start that does not off 8123.
export PREVIEW_PORT="$(free_port)"
ids() { python3 -c 'import json,sys;print(" ".join(json.loads(l)["id"] for l in sys.stdin if l.strip()))'; }
# field <file> <id> <key>: one row's field as JSON; unparseable lines skipped.
field() { python3 -c 'import json,sys
rows={}
for l in open(sys.argv[1],"rb").read().split(b"\n"):
    try: r=json.loads(l)
    except ValueError: continue
    rows[r["id"]]=r
print(json.dumps(rows[sys.argv[2]][sys.argv[3]]))' "$@"; }
inode() { python3 -c 'import os,sys;print(os.stat(sys.argv[1]).st_ino)' "$1"; }

# ---- list on a docroot with no feedback yet -----------------------------------
D="$T/root"; mkdir -p "$D"
out="$(bash "$R" list --docroot "$D")"; rc=$?
[ "$rc" = 0 ] && [ -z "$out" ] && ok || bad "list, no file" "want exit 0 and no output, got $rc: $out"
out="$(bash "$R" list --docroot "$T/missing")"; rc=$?
[ "$rc" = 0 ] && [ -z "$out" ] && ok || bad "list, no docroot" "want exit 0 and no output, got $rc: $out"

# ---- list: unread open rows; --all; one escaped line per row ------------------
python3 - "$D/.feedback.jsonl" <<'EOF'
import json, sys
def row(i, **kw):
    r = {"id": i, "ts": "2026-11-12T10:00:00Z", "page": "current.html", "kind": "note", "variant": "B", "anchor": None,
         "text": "n", "context": {}, "status": "open", "reply": "", "handed_out": False}
    r.update(kw)
    return json.dumps(r, ensure_ascii=False)
with open(sys.argv[1], "w", encoding="utf-8") as h:
    h.write(row("aa01", kind="pick", text="") + "\n")
    h.write(row("aa02", handed_out=True) + "\n")
    h.write("garbage, not json\n")
    h.write(row("aa03", status="addressed", reply="done") + "\n")
    h.write(row("aa04", text="\x1b[31mred\u200bzero\u2028sep\nline2\U000e0041vs\U000e0100fill\u3164blank\u2800") + "\n")
EOF
sum_before="$(cksum < "$D/.feedback.jsonl")"
out="$(bash "$R" list --docroot "$D")"; rc=$?
[ "$rc" = 0 ] && [ "$(printf '%s\n' "$out" | ids)" = "aa01 aa04" ] && ok || bad "list unread" "want aa01 aa04, got $rc: $out"
[ "$(printf '%s\n' "$out" | wc -l | tr -d ' ')" = 2 ] && ok || bad "list one line per row" "$out"
printf '%s' "$out" | LC_ALL=C grep -q "$(printf '\033')" && bad "list escapes ESC" "a raw ESC byte reached the output" || ok
printf '%s' "$out" | grep -qF "$(printf '\342\200\213')" && bad "list escapes U+200B" "a raw zero-width space reached the output" || ok
printf '%s' "$out" | grep -qF "$(printf '\342\200\250')" && bad "list escapes U+2028" "a raw line separator reached the output" || ok
printf '%s' "$out" | grep -qF "$(printf '\363\240\201\201')" && bad "list escapes a tag character" "a raw U+E0041 reached the output" || ok
printf '%s' "$out" | grep -qF "$(printf '\363\240\204\200')" && bad "list escapes a variation selector" "a raw U+E0100 reached the output" || ok
printf '%s' "$out" | grep -qF "$(printf '\343\205\244')" && bad "list escapes the Hangul filler" "a raw U+3164 reached the output" || ok
printf '%s' "$out" | grep -qF "$(printf '\342\240\200')" && bad "list escapes the blank Braille cell" "a raw U+2800 reached the output" || ok
printf '%s\n' "$out" | python3 -c '
import json,sys
r=[json.loads(l) for l in sys.stdin][1]
assert r["text"]=="\x1b[31mred\u200bzero\u2028sep\nline2\U000e0041vs\U000e0100fill\u3164blank\u2800", repr(r["text"])' 2>/dev/null && ok || bad "list keeps the text" "escaped output does not decode to the stored text"
out="$(bash "$R" list --docroot "$D" --all)"
[ "$(printf '%s\n' "$out" | ids)" = "aa01 aa02 aa03 aa04" ] && ok || bad "list --all" "want aa01..aa04, got: $out"
[ "$(cksum < "$D/.feedback.jsonl")" = "$sum_before" ] && ok || bad "list is read-only" "list changed the file"

# ---- reply: one row rewritten by rename, the rest byte for byte ---------------
ino="$(inode "$D/.feedback.jsonl")"
lines_before="$(sed -n '1p;2p;3p;4p' "$D/.feedback.jsonl")"
out="$(bash "$R" reply --docroot "$D" --id aa04 --status addressed --text "$(printf 'fixed the colour\nsecond line')")"; rc=$?
[ "$rc" = 0 ] && ok || bad "reply exit" "want 0, got $rc: $out"
[ "$(field "$D/.feedback.jsonl" aa04 status)" = '"addressed"' ] && ok || bad "reply status" "$(field "$D/.feedback.jsonl" aa04 status)"
[ "$(field "$D/.feedback.jsonl" aa04 reply)" = '"fixed the colour second line"' ] && ok || bad "reply is one line" "$(field "$D/.feedback.jsonl" aa04 reply)"
[ "$(field "$D/.feedback.jsonl" aa04 handed_out)" = true ] && ok || bad "reply marks handed out" "$(field "$D/.feedback.jsonl" aa04 handed_out)"
[ "$(sed -n '1p;2p;3p;4p' "$D/.feedback.jsonl")" = "$lines_before" ] && ok || bad "reply keeps other rows" "rows 1-4 (garbage line included) changed"
[ "$(inode "$D/.feedback.jsonl")" != "$ino" ] && ok || bad "reply is a rename" "the file was rewritten in place (same inode)"
ls -A "$D" | grep -q '^\.feedback-.*\.tmp$' && bad "reply temp file" "a temp file was left: $(ls -A "$D")" || ok
printf '%s\n' "$out" | ids | grep -qx aa04 && ok || bad "reply prints the row" "$out"
for args in "--id aa01 --status open" "--id aa01" "--status addressed" "--id aa01 --status addressed --text"; do
  bash "$R" reply --docroot "$D" $args >/dev/null 2>&1; rc=$?
  [ "$rc" = 2 ] && ok || bad "reply bad arguments '$args'" "want exit 2, got $rc"
done
bash "$R" reply --docroot "$D" --id nope --status dismissed >/dev/null 2>&1; rc=$?
[ "$rc" = 5 ] && ok || bad "reply unknown id" "want exit 5, got $rc"
bash "$R" frobnicate >/dev/null 2>&1; rc=$?
[ "$rc" = 2 ] && ok || bad "unknown subcommand" "want exit 2, got $rc"

# ---- wait: hands out what is unread now, then times out ------------------------
out="$(bash "$R" wait --docroot "$D" --timeout 5)"; rc=$?
[ "$rc" = 0 ] && [ "$(printf '%s\n' "$out" | ids)" = aa01 ] && ok || bad "wait, row already unread" "want aa01, got $rc: $out"
[[ "$(field "$D/.feedback.jsonl" aa01 handed_out)" =~ ^\"[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z\"$ ]] && ok || bad "wait marks handed out with a time" "$(field "$D/.feedback.jsonl" aa01 handed_out)"
[ "$(field "$D/.feedback.jsonl" aa01 status)" = '"open"' ] && ok || bad "wait keeps the status" "$(field "$D/.feedback.jsonl" aa01 status)"
[ -z "$(bash "$R" list --docroot "$D")" ] && ok || bad "list after wait" "a handed-out row is still listed"
start=$SECONDS
out="$(bash "$R" wait --docroot "$D" --timeout 1)"; rc=$?
[ "$rc" = 3 ] && [ -z "$out" ] && ok || bad "wait timeout" "want exit 3 and no output, got $rc: $out"
[ $((SECONDS - start)) -ge 1 ] && ok || bad "wait timeout length" "returned before 1 s"
bash "$R" wait --docroot "$D" --timeout soon >/dev/null 2>&1; rc=$?
[ "$rc" = 2 ] && ok || bad "wait bad timeout" "want exit 2, got $rc"

# ---- handed out is a 15-minute lease while the row stays open ------------------
L="$T/lease"; mkdir -p "$L"
python3 - "$L/.feedback.jsonl" <<'EOF'
import json, sys, time
ago = lambda m: time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime(time.time() - m * 60))
with open(sys.argv[1], "w") as h:
    for i, out in (("ls01", ago(20)), ("ls02", ago(5))):
        h.write(json.dumps({"id": i, "page": "current.html", "kind": "note", "variant": "A", "anchor": None, "text": "t",
                            "context": {}, "status": "open", "reply": "", "handed_out": out}) + "\n")
EOF
out="$(bash "$R" list --docroot "$L")"
[ "$(printf '%s\n' "$out" | ids)" = ls01 ] && ok || bad "lease: list" "want ls01 (handed out 20 min ago, still open), got: $out"
out="$(bash "$R" wait --docroot "$L" --timeout 2)"; rc=$?
[ "$rc" = 0 ] && [ "$(printf '%s\n' "$out" | ids)" = ls01 ] && ok || bad "lease: wait" "want ls01 again, got $rc: $out"
[ -z "$(bash "$R" list --docroot "$L")" ] && ok || bad "lease: renewed" "the row is still listed after wait handed it out again"
# A pick has no reply step, so nothing ever closes it: once handed out it must stay handed out, or every later pass re-reads an old answer.
python3 - "$L/.feedback.jsonl" <<'EOF'
import json, sys, time
ago = time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime(time.time() - 20 * 60))
with open(sys.argv[1], "w") as h:
    h.write(json.dumps({"id": "pk01", "page": "current.html", "kind": "pick", "variant": "B", "anchor": None, "text": "",
                        "context": {}, "status": "open", "reply": "", "handed_out": ago}) + "\n")
EOF
[ -z "$(bash "$R" list --docroot "$L")" ] && ok || bad "lease: pick" "a pick handed out 20 min ago was listed again"
out="$(bash "$R" wait --docroot "$L" --timeout 1)"; rc=$?
[ "$rc" = 3 ] && [ -z "$out" ] && ok || bad "lease: pick wait" "want a timeout (3) and no output, got $rc: $out"

# ---- a row reaches stdout before it is marked: a waiter that cannot write hands nothing out ----
if [ -w /dev/full ]; then
  printf '%s\n' '{"id":"pf01","page":"current.html","kind":"note","variant":"A","anchor":null,"text":"t","context":{},"status":"open","reply":"","handed_out":false}' > "$L/.feedback.jsonl"
  bash "$R" wait --docroot "$L" --timeout 2 >/dev/full 2>/dev/null
  [ "$(bash "$R" list --docroot "$L" | ids)" = pf01 ] && ok || bad "print before mark" "a wait whose output failed still marked the row handed out"
else echo "SKIP: no /dev/full — print-before-mark not exercised"; fi

# ---- wait re-reads only when the file's size or mtime moves ---------------------
printf '%s\n' '{"id":"rr01","page":"current.html","kind":"note","variant":"A","anchor":null,"text":"t","context":{},"status":"shut","reply":"","handed_out":false}' > "$L/.feedback.jsonl"
bash "$R" wait --docroot "$L" --timeout 3 > "$T/rr.out" 2>&1 & rrw=$!; pids="$pids $rrw"
sleep 1
python3 - "$L/.feedback.jsonl" <<'EOF'
import os, sys
p = sys.argv[1]; st = os.stat(p)
with open(p, "r+b") as h:
    data = h.read(); h.seek(0); h.write(data.replace(b'"shut"', b'"open"'))
os.utime(p, ns=(st.st_atime_ns, st.st_mtime_ns))
EOF
wait "$rrw"; rc=$?
[ "$rc" = 3 ] && ok || bad "wait skips an unchanged file" "want exit 3 (size and mtime unchanged, no re-read), got $rc: $(cat "$T/rr.out")"
[ "$(bash "$R" list --docroot "$L" | ids)" = rr01 ] && ok || bad "wait re-read fixture" "the in-place edit did not open rr01"

# ---- end to end: a note posted to serve.py during the wait ends it ------------
E="$T/live"; mkdir -p "$E"; cp "$SHELL_HTML" "$E/current.html"
port="$(free_port)"; base="http://127.0.0.1:$port"
python3 "$SERVE" --docroot "$E" --port "$port" >"$T/serve.log" 2>&1 &
srv=$!; pids="$pids $srv"
for _ in $(seq 1 50); do grep -q '^Serving ' "$T/serve.log" 2>/dev/null && break; sleep 0.1; done
post() { curl -s -o /dev/null -w '%{http_code}' --max-time 5 -X POST -H 'X-Preview-Feedback: 1' -H 'Expect:' --data "$1" "$base/_feedback"; }
bash "$R" wait --docroot "$E" --timeout 15 >"$T/wait.out" 2>&1 &
waiter=$!; pids="$pids $waiter"
sleep 1
start=$SECONDS
got="$(post '{"page":"current.html","kind":"note","variant":"B","text":"tighter spacing","anchor":{"selector":"#vd-b > .vd-content","tag":"div","text":"","rect":{"x":0,"y":0,"w":10,"h":10}},"context":{"viewport":{"w":900,"h":700}}}')"
[ "$got" = 200 ] && ok || bad "e2e post" "want 200, got $got"
wait "$waiter"; rc=$?
[ "$rc" = 0 ] && grep -q '"tighter spacing"' "$T/wait.out" && ok || bad "e2e wait" "want exit 0 with the note, got $rc: $(cat "$T/wait.out")"
[ $((SECONDS - start)) -lt 5 ] && ok || bad "e2e wait latency" "took $((SECONDS - start)) s after the post"
note_id="$(ids < "$T/wait.out")"
[ -z "$(bash "$R" list --docroot "$E")" ] && ok || bad "e2e list after wait" "the handed-out note is still unread"
pick_e='{"page":"current.html","kind":"pick","variant":"E","pass":2,"switchers":{"palette":"Ocean","style":"Soft","type":"Serif"}}'
got="$(post "$pick_e")"
out="$(bash "$R" wait --docroot "$E" --timeout 5)"; rc=$?
[ "$got" = 200 ] && [ "$rc" = 0 ] && [ "$(printf '%s\n' "$out" | python3 -c 'import json,sys;r=json.loads(sys.stdin.readline());print(json.dumps([r["variant"],r["pass"],r["switchers"]],sort_keys=True))' 2>/dev/null)" = '["E", 2, {"palette": "Ocean", "style": "Soft", "type": "Serif"}]' ] && ok \
  || bad "wait prints pass and switchers" "want pick E with pass 2 and its look, got post $got, wait $rc: $out"
# the user picks the same frame again after the agent read the first pick: wait must get a new row, not run out its timeout
read_id="$(printf '%s\n' "$out" | ids)"
got="$(post "$pick_e")"
out="$(bash "$R" wait --docroot "$E" --timeout 5)"; rc=$?
again_id="$(printf '%s\n' "$out" | ids)"
[ "$got" = 200 ] && [ "$rc" = 0 ] && [ -n "$again_id" ] && [ "$again_id" != "$read_id" ] && ok \
  || bad "repeat after hand-out stored" "want a second pick E row from wait, got post $got, wait $rc: $out"

# ---- posts racing rewrites: no row is lost (padding makes each rewrite slow enough to be hit; 3000 rows stay under serve.py's 2 MiB cap) ----
python3 -c '
import json,sys
with open(sys.argv[1],"a") as h:
    for i in range(3000):
        h.write(json.dumps({"id":"pad%d"%i,"page":"old.html","kind":"note","variant":None,"anchor":None,"text":"p"*400,"context":{},"status":"dismissed","reply":"","handed_out":True})+"\n")' "$E/.feedback.jsonl"
n_before="$(bash "$R" list --docroot "$E" --all | wc -l | tr -d ' ')"
( for i in $(seq 1 60); do post "{\"page\":\"current.html\",\"kind\":\"pick\",\"variant\":\"A\",\"pass\":$((i % 9 + 1)),\"text\":\"r$i\"}" >/dev/null; done ) &
poster=$!; pids="$pids $poster"
i=0; while kill -0 "$poster" 2>/dev/null; do i=$((i+1)); bash "$R" reply --docroot "$E" --id "$note_id" --status addressed --text "pass $i" >/dev/null; done
wait "$poster"
n="$(bash "$R" list --docroot "$E" --all | wc -l | tr -d ' ')"
[ "$n_before" -ge 3000 ] && [ "$n" = $((n_before + 60)) ] && ok || bad "posts racing rewrites ($i rewrites)" "want the $n_before rows from before the 60 posts plus 60, got $n"
# serve.py keeps 30 characters of this 31-character theme, so its last word is cut: the scheme field is what shot reads below
cut_id="$(curl -s --max-time 5 -X POST -H 'X-Preview-Feedback: 1' -H 'Expect:' "$base/_feedback" --data '{"page":"current.html","kind":"note","variant":"A","text":"cut",
  "anchor":{"selector":"p","tag":"p","text":"","rect":{}},"context":{"theme":"'"$(printf 'n%.0s' $(seq 26))"' dark","scheme":"dark"}}' | python3 -c 'import json, sys; print(json.load(sys.stdin)["id"])')"
kill "$srv" 2>/dev/null; wait "$srv" 2>/dev/null

# ---- shot -------------------------------------------------------------------------
pick_id="$(bash "$R" list --docroot "$E" --all | python3 -c 'import json,sys;print([r["id"] for r in map(json.loads,sys.stdin) if r["kind"]=="pick"][0])')"
bash "$R" shot --docroot "$E" --id "$pick_id" >/dev/null 2>&1; rc=$?
[ "$rc" = 5 ] && ok || bad "shot on a pick" "want exit 5 (no anchor), got $rc"
bash "$R" shot --docroot "$E" --id nope >/dev/null 2>&1; rc=$?
[ "$rc" = 5 ] && ok || bad "shot unknown id" "want exit 5, got $rc"
printf '%s\n' '{"id":"esc1","page":"../outside.html","kind":"note","variant":"A","text":"x","anchor":{"selector":"p","tag":"p","text":"","rect":{}},"context":{},"status":"open","reply":"","handed_out":true}' >> "$E/.feedback.jsonl"
printf '<p>outside</p>\n' > "$T/outside.html"
bash "$R" shot --docroot "$E" --id esc1 >/dev/null 2>&1; rc=$?
[ "$rc" = 5 ] && ok || bad "shot outside the docroot" "want exit 5, got $rc"
out="$(PREVIEW_BROWSER="$T/no-such-browser" bash "$R" shot --docroot "$E" --id "$note_id" 2>&1)"; rc=$?
[ "$rc" = 4 ] && [ "$(printf '%s\n' "$out" | wc -l | tr -d ' ')" = 1 ] && ok || bad "shot without a browser" "want exit 4 and one line, got $rc: $out"
out="$(PREVIEW_BROWSER="$T/no-such-browser" bash "$R" shot --docroot "$E" --id "$note_id" 2>/dev/null)"
[ -z "$out" ] && ok || bad "shot without a browser: stdout" "the message went to stdout, where png=\$(shot) takes it for a path: $out"
# Run through a symlink in another folder, find-browser.sh is not beside it: exit 1 naming it, not "no browser".
mkdir -p "$T/linked"; ln -s "$R" "$T/linked/preview-feedback.sh"
out="$(bash "$T/linked/preview-feedback.sh" shot --docroot "$E" --id "$note_id" 2>&1)"; rc=$?
[ "$rc" = 1 ] && case "$out" in *find-browser.sh*) true ;; *) false ;; esac && ok || bad "find-browser.sh missing" "want exit 1 naming it, got $rc: $out"

# A stand-in browser records its arguments and its parent, writes a PNG signature, exits $FAKE_RC.
fake="$T/fake-browser"
cat > "$fake" <<'EOF'
#!/bin/sh
: > "$FAKE_LOG"
for a in "$@"; do printf '%s\n' "$a" >> "$FAKE_LOG"; done
ps -o comm= -p "$PPID" > "$FAKE_LOG.parent" 2>/dev/null
for a in "$@"; do case "$a" in --screenshot=*) printf '\211PNG\r\n\032\n' > "${a#--screenshot=}" ;; esac; done
exit "${FAKE_RC:-0}"
EOF
chmod +x "$fake"
shoot() { FAKE_LOG="$T/fake.log" PREVIEW_BROWSER="$fake" bash "$R" shot --docroot "$E" --id "$note_id" "$@"; }
out="$(shoot 2>&1)"; rc=$?
[ "$rc" = 0 ] && ok || bad "shot, stand-in browser" "want exit 0, got $rc: $out"
case "$(tail -n 1 "$T/fake.log")" in file://*/current.html\?*) ok ;; *) bad "shot, no server: the file" "want file://…/current.html?…, got $(tail -n 1 "$T/fake.log")" ;; esac
if [ "$(id -u)" = 0 ]; then grep -qx -- --no-sandbox "$T/fake.log" && ok || bad "shot as root" "--no-sandbox missing; Chrome will not start as root without it"
else grep -qx -- --no-sandbox "$T/fake.log" && bad "shot sandbox" "--no-sandbox passed without root or PREVIEW_BROWSER_NO_SANDBOX=1" || ok; fi
grep -q -- '^--user-data-dir=' "$T/fake.log" && ok || bad "shot profile" "no temp --user-data-dir"
# N9 (review 2026-12-06): shot runs the page's script, so it gets the network lockdown preview-check.sh gives its browser.
grep -qx -- '--proxy-server=http://127.0.0.1:9' "$T/fake.log" && ok || bad "shot lockdown: proxy" "no dead --proxy-server: page script reaches the network"
grep -Fqx -- '--host-resolver-rules=MAP * ~NOTFOUND, EXCLUDE 127.0.0.1' "$T/fake.log" && ok || bad "shot lockdown: names" "no --host-resolver-rules: page script resolves names"
grep -qx -- '--webrtc-ip-handling-policy=disable_non_proxied_udp' "$T/fake.log" && ok || bad "shot lockdown: webrtc" "no WebRTC UDP policy"
if command -v timeout >/dev/null 2>&1; then
  [ "$(tr -d ' ' < "$T/fake.log.parent")" = timeout ] && ok || bad "shot time limit" "the browser's parent is $(cat "$T/fake.log.parent"), not timeout"
fi
PREVIEW_BROWSER_NO_SANDBOX=1 shoot >/dev/null 2>&1
grep -qx -- --no-sandbox "$T/fake.log" && ok || bad "shot sandbox opt-in" "PREVIEW_BROWSER_NO_SANDBOX=1 did not pass --no-sandbox"
out="$(FAKE_RC=7 shoot 2>&1)"; rc=$?
[ "$rc" != 0 ] && case "$out" in *7*) true ;; *) false ;; esac && ok || bad "shot, browser fails" "want a non-zero exit naming the browser's exit 7, got $rc: $out"

# With the server running (preview.sh's pid and URL files), shot loads the page over http from loopback.
sport="$(free_port)"
bash "$here/../preview.sh" --docroot "$E" --port "$sport" >/dev/null 2>&1
out="$(shoot 2>&1)"; rc=$?
u="$(tail -n 1 "$T/fake.log")"
case "$u" in "http://127.0.0.1:$sport/current.html?"*static=1*_outline=*) ok ;; *) bad "shot, server running: http" "want http://127.0.0.1:$sport/current.html?static=1&_outline=…, got $rc: $u" ;; esac

# no_browser <what>: the SKIP line for cases that need a real browser; a failure under PREVIEW_REQUIRE_BROWSER=1.
no_browser() {
  echo "SKIP: no Chromium-family browser here (PREVIEW_BROWSER, PATH, Playwright's cache): $1 is not exercised"
  [ "${PREVIEW_REQUIRE_BROWSER:-}" != 1 ] || bad "$1" "PREVIEW_REQUIRE_BROWSER=1 and no browser was found"
}
shoot_real() {
  out="$(bash "$R" shot --docroot "$E" --id "$note_id" 2>&1)"; rc=$?
  if [ "$rc" = 4 ]; then no_browser "the PNG half of shot ($1)"; return; fi
  png="$(printf '%s\n' "$out" | tail -n 1)"
  [ "$rc" = 0 ] && [ "$png" = "$E/.feedback-shots/$note_id.png" ] && ok || bad "shot path ($1)" "want exit 0 and $E/.feedback-shots/$note_id.png, got $rc: $out"
  python3 - "$png" <<'EOF' 2>&1 | grep . && bad "shot PNG ($1)" "see above" || ok
import struct, sys
data = open(sys.argv[1], "rb").read()
assert data[:8] == b"\x89PNG\r\n\x1a\n", data[:8]
assert struct.unpack(">II", data[16:24]) == (900, 700), struct.unpack(">II", data[16:24])
EOF
}
shoot_real "over http"
bash "$here/../preview.sh" --docroot "$E" --stop >/dev/null 2>&1
shoot_real "from the file"

# ---- shot in the row's look -------------------------------------------------------
# shot_url <docroot> <id>: the URL shot hands the stand-in browser for that row.
shot_url() { : > "$T/fake.log"; FAKE_LOG="$T/fake.log" PREVIEW_BROWSER="$fake" bash "$R" shot --docroot "$1" --id "$2" >/dev/null 2>&1; tail -n 1 "$T/fake.log"; }
# query <url>: its query string as JSON, every value of a repeated key kept.
query() { python3 -c 'import json, sys
from urllib.parse import parse_qs, urlsplit
print(json.dumps(parse_qs(urlsplit(sys.argv[1]).query, keep_blank_values=True), sort_keys=True))' "$1"; }
python3 - "$E/.feedback.jsonl" <<'EOF'
import json, sys
def note(i, **kw):
    r = {"id": i, "page": "current.html", "kind": "note", "variant": "A", "text": "x", "anchor": {"selector": "p", "tag": "p", "text": "", "rect": {}},
         "context": {}, "status": "open", "reply": "", "handed_out": True}
    r.update(kw)
    return json.dumps(r) + "\n"
with open(sys.argv[1], "a") as h:
    h.write(note("lk01", switchers={"palette": "Moss and stone", "style": "Soft", "type": "Serif"}, context={"theme": "Moss and stone dark"}))
    h.write(note("lk02", switchers={"palette": "Berry&_scheme=dark&static=0#x"}, context={"theme": "x light"}))
    h.write(note("lk03", switchers={"palette": None, "style": 7}, context={"theme": "Harbour morning at dawn in win"}))
    h.write(note("lk04", context={"theme": "project dark"}))
    h.write(note("lk05", context={"theme": "Morning light", "scheme": "dark"}))
    h.write(note("lk06", context={"theme": "x dark", "scheme": None}))
    h.write(note("lk07", context={"theme": "x dark", "scheme": "Dark"}))
EOF
got="$(query "$(shot_url "$E" lk01)")"
[ "$got" = '{"_outline": ["p"], "_palette": ["Moss and stone"], "_scheme": ["dark"], "_style": ["Soft"], "_type": ["Serif"], "static": ["1"]}' ] && ok \
  || bad "shot URL carries the row's look" "want the palette, style and type, and the scheme after the theme's last space, got $got"
got="$(query "$(shot_url "$E" lk02)")"
[ "$got" = '{"_outline": ["p"], "_palette": ["Berry&_scheme=dark&static=0#x"], "_scheme": ["light"], "static": ["1"]}' ] && ok \
  || bad "shot URL keeps a name with URL syntax in it one value" "want the whole name under _palette, _scheme light and static 1, got $got"
# serve.py stores a name it refuses as null: passed on as text, it would select an option named None.
got="$(query "$(shot_url "$E" lk03)")"
[ "$got" = '{"_outline": ["p"], "static": ["1"]}' ] && ok || bad "shot URL leaves out a refused name, a number and a cut theme" "want static and _outline alone, got $got"
got="$(query "$(shot_url "$E" lk04)")"
[ "$got" = '{"_outline": ["p"], "_scheme": ["dark"], "static": ["1"]}' ] && ok || bad "shot URL for a row from before the look fields" "want its scheme and no look name, got $got"
got="$(query "$(shot_url "$E" lk05)")"
[ "$got" = '{"_outline": ["p"], "_scheme": ["dark"], "static": ["1"]}' ] && ok || bad "shot URL takes the scheme from the row's own field" "the row holds scheme dark under a theme ending in light: want _scheme dark, got $got"
# serve.py stores null for a post that sends no scheme, as a page copied from an older shell does.
got="$(query "$(shot_url "$E" lk06)")"
[ "$got" = '{"_outline": ["p"], "_scheme": ["dark"], "static": ["1"]}' ] && ok || bad "shot URL for a row whose scheme is null" "want the theme's last word, dark, got $got"
got="$(query "$(shot_url "$E" lk07)")"
[ "$got" = '{"_outline": ["p"], "static": ["1"]}' ] && ok || bad "shot URL for a scheme that is neither light nor dark" "the theme is read only for a row with no scheme: want no _scheme, got $got"
got="$(query "$(shot_url "$E" "$cut_id")")"
cut_theme="$(field "$E/.feedback.jsonl" "$cut_id" context | python3 -c 'import json, sys; t = json.load(sys.stdin)["theme"]; print(len(t), t[-4:])' 2>&1 | tail -n 1)"
[ "$cut_theme" = "30  dar" ] && [ "$got" = '{"_outline": ["p"], "_scheme": ["dark"], "static": ["1"]}' ] && ok \
  || bad "shot URL for a posted row whose theme was cut" "want a stored theme of 30 characters ending in ' dar' and _scheme dark, got '$cut_theme' and $got"

. "$here/../find-browser.sh"
if browser="$(find_browser)"; then
  K="$T/look"; mkdir -p "$K"
  bash "$here/shell-controls.test.sh" --emit "$T/pages" >/dev/null 2>&1 && cp "$T/pages/look-5.html" "$T/pages/look-authored.html" "$K/" \
    || bad "look fixtures" "shell-controls.test.sh --emit did not write look-5.html and look-authored.html"
  kport="$(free_port)"
  bash "$here/../preview.sh" --docroot "$K" --port "$kport" >/dev/null 2>&1
  # noted <page> <palette> <style> <type> <scheme> [<width> <height> [<selector> [<scheme field>]]]: a note posted to serve.py under that look, as the shell posts it, on frame A's table in a 900 by 700 window unless told otherwise, context.scheme sent only when given; prints the stored row's id.
  noted() {
    curl -s --max-time 5 -X POST -H 'X-Preview-Feedback: 1' -H 'Expect:' "http://127.0.0.1:$kport/_feedback" --data '{"page":"'"$1"'","kind":"note","variant":"A","text":"look",
      "switchers":{"palette":"'"$2"'","style":"'"$3"'","type":"'"$4"'"},"anchor":{"selector":"'"${8:-#vd-a > .vd-content > table}"'","tag":"table","text":"","rect":{}},
      "context":{"viewport":{"w":'"${6:-900}"',"h":'"${7:-700}"'},"theme":"'"$2 $5"'"'"${9:+,\"scheme\":\"$9\"}"'}}' | python3 -c 'import json, sys; print(json.load(sys.stdin)["id"])'
  }
  # png_facts <png> paper|placed. paper: the colour 3 px left of the red outline's left edge, halfway down it; the outlined table starts at the frame content's padding, so that pixel is the content's paper. placed: "<width> <height> <rows above the header that are one flat colour, not its paper> <whole|top|bottom|sides|none: which of the outline's edges the PNG holds> <below|not-below the header's last row> (the rows)".
  png_facts() {
    python3 - "$@" <<'EOF' 2>&1 | tail -n 1
import struct, sys, zlib
data = open(sys.argv[1], "rb").read()
pos, packed = 8, b""
while pos < len(data):
    size, kind = struct.unpack(">I4s", data[pos:pos + 8])
    if kind == b"IHDR":
        w, h, depth, colour, _, _, interlace = struct.unpack(">IIBBBBB", data[pos + 8:pos + 21])
    if kind == b"IDAT":
        packed += data[pos + 8:pos + 8 + size]
    pos += size + 12
assert depth == 8 and colour in (2, 6) and not interlace, "a PNG this reader does not decode: depth %d, colour type %d, interlace %d" % (depth, colour, interlace)
bpp = 3 if colour == 2 else 4
raw, stride, rows, prev = zlib.decompress(packed), w * bpp + 1, [], bytearray(w * bpp)
for y in range(h):
    kind, line = raw[y * stride], bytearray(raw[y * stride + 1:(y + 1) * stride])
    if kind == 2:
        line = bytearray((x + up) & 255 for x, up in zip(line, prev))
    elif kind:
        for i in range(len(line)):
            left, corner, up = (line[i - bpp], prev[i - bpp], prev[i]) if i >= bpp else (0, 0, prev[i])
            if kind == 4:
                a, b, c = abs(up - corner), abs(left - corner), abs(left + up - 2 * corner)
                add = left if a <= b and a <= c else up if b <= c else corner
            else:
                add = left if kind == 1 else (left + up) // 2
            line[i] = (line[i] + add) & 255
    rows.append(line)
    prev = line
outline = bytes((225, 29, 72))
if sys.argv[2] == "placed":
    flat = [bytes(line[:3]) if line == line[:bpp] * w else None for line in rows]
    # The header ends in its bottom border, the first flat row that is not a grey; the flat row above the border is the header's paper.
    border = next((y for y, c in enumerate(flat) if c and max(c) - min(c) > 40), -1)
    paper = flat[border - 1] if border > 0 else None
    blank = 0 if flat[0] in (None, paper) else next((y for y, c in enumerate(flat) if c != flat[0]), h)
    while 0 <= border < h - 1 and flat[border + 1] == flat[border]:
        border += 1
    cols = {y: [x for x in range(w) if line[x * bpp:x * bpp + 3] == outline] for y, line in enumerate(rows) if outline in line}
    ys = [y for y in cols if cols[y]]
    xs = [x for y in ys for x in cols[y]]
    # An edge fills its row; where the header or the PNG's end cuts the outline, the row holds its two sides alone.
    top, bottom = (2 * len(cols[y]) > max(xs) - min(xs) for y in (min(ys), max(ys))) if ys else (False, False)
    print(w, h, blank, ("sides", "bottom", "top", "whole")[2 * top + bottom] if ys else "none", "below" if ys and min(ys) > border >= 0 else "not-below",
          "(the header's last row is %d, the outline's rows are %s)" % (border, "%d to %d" % (min(ys), max(ys)) if ys else "none"))
    sys.exit()
edge = {}
for y, line in enumerate(rows):
    i = line.find(outline)
    while i > 0 and i % bpp:
        i = line.find(outline, i + 1)
    if i >= 0:
        edge[y] = i // bpp
assert edge, "no pixel of the outline's colour in the PNG"
x = min(edge.values())
assert x >= 3, "the outline starts at the PNG's left edge"
ys = [y for y in edge if edge[y] == x]
print(*rows[ys[len(ys) // 2]][(x - 3) * bpp:(x - 3) * bpp + 3])
EOF
  }
  # shot_facts <id> paper|placed: png_facts of the row's real screenshot, or what shot printed when it failed.
  shot_facts() { local png; png="$(bash "$R" shot --docroot "$K" --id "$1" 2>&1)" && png_facts "$png" "$2" || echo "shot exited $?: $png"; }
  # dom_look <url>: the look a real browser leaves on the page's html tag, as "palette style type scheme".
  dom_look() {
    local profile sandbox="" limit=""
    profile="$(mktemp -d "$T/profile.XXXXXX")"
    { [ "$(id -u)" = 0 ] || [ "${PREVIEW_BROWSER_NO_SANDBOX:-}" = 1 ]; } && sandbox="--no-sandbox"
    command -v timeout >/dev/null 2>&1 && limit="timeout 30"
    $limit "$browser" --headless=new --disable-gpu $sandbox --no-first-run --no-default-browser-check --user-data-dir="$profile" --dump-dom "$1" 2>/dev/null | python3 -c 'import re, sys
tag = re.search(r"<html[^>]*>", sys.stdin.read())
tag = tag.group(0) if tag else ""
print(" ".join((re.findall(r"data-vd-%s=\"([^\"]*)\"" % kind, tag) or ["-"])[0] for kind in ("palette", "style", "type", "scheme")))'
    rm -rf "$profile"
  }

  berry="$(shot_facts "$(noted look-5.html Berry Soft Sans light)" paper)"
  first="$(shot_facts "$(noted look-5.html Neutral Soft Sans light)" paper)"
  [ "$berry" = "255 245 248" ] && [ "$first" = "255 255 255" ] && ok \
    || bad "shot renders the row palette (pixel sample)" "want Berry's paper 255 245 248 beside the outline, and the first palette's 255 255 255 for a row under it, got '$berry' and '$first'"
  gone="$(shot_facts "$(noted look-5.html Plum Soft Sans light)" paper)"
  [ "$gone" = "255 255 255" ] && ok || bad "shot, a palette the page lacks" "want exit 0 and the first palette's paper 255 255 255, got '$gone'"

  # Chrome's --screenshot writes the document's first screen wherever the window is scrolled, after resizing the window to the row's viewport.
  for size in "1280 800" "900 700" "640 480" "375 800"; do
    vw=${size% *}; vh=${size#* }
    got="$(shot_facts "$(noted look-5.html Neutral Soft Sans light "$vw" "$vh")" placed)"
    case "$got" in "$vw $vh 0 "*) ok ;; *) bad "shot has no blank band above the header" "at $vw by $vh: want a $vw by $vh PNG with no blank row above the header, got $got" ;; esac
    case "$got" in "$vw $vh "*" whole below "*) ok ;; *) bad "shot keeps the noted element in the picture at $vw by $vh" "want a $vw by $vh PNG with the whole outline below the header, got $got" ;; esac
  done
  # Laid out 500 wide until the capture: a shift worked out before the resize is wrong for the 375 px page.
  got="$(shot_facts "$(noted look-5.html Neutral Soft Sans light 375 800 "#vd-c > .vd-content .vd-detail")" placed)"
  case "$got" in "375 800 0 whole below "*) ok ;; *) bad "shot keeps an element further down the page in the picture at 375 by 800" "want the header on the first row and frame C's whole outline below it, got $got" ;; esac
  # The noted table is made 1200 px tall: its natural height (190 px in CI's Chrome, over 214 locally) is a font metric, not a premise.
  python3 - "$K/look-5.html" "$K/look-tall.html" <<'PY'
import sys
s = open(sys.argv[1]).read()
i = s.index('<table class="vd-table">', s.index('id="vd-a"'))
open(sys.argv[2], "w").write(s[:i] + '<table class="vd-table" style="height:1200px">' + s[i + len('<table class="vd-table">'):])
PY
  got="$(shot_facts "$(noted look-tall.html Neutral Soft Sans light 640 400)" placed)"
  case "$got" in "640 400 0 top below "*) ok ;; *) bad "shot shows the top of an element taller than the room under the header" "want the outline's top edge below the header and its bottom edge past the PNG's end, got $got" ;; esac
  # At 320 by 480 the header is over 55% of the window and scrolls away with the page: frame C's content fits the picture only when no room is kept for it.
  got="$(shot_facts "$(noted look-5.html Neutral Soft Sans light 320 480 "#vd-c > .vd-content")" placed)"
  first="$(printf '%s\n' "$got" | sed -n 's/.*the outline.s rows are \([0-9][0-9]*\) to .*/\1/p')"; last="$(printf '%s\n' "$got" | sed -n 's/.*the outline.s rows are [0-9][0-9]* to \([0-9][0-9]*\)).*/\1/p')"
  # The frame clips this outline's sides, so "whole" alone would read a top edge as both: the bottom edge has to be a band of its own, further down.
  case "$got" in "320 480 0 whole "*) [ -n "$first" ] && [ -n "$last" ] && [ "$((first + 5))" -le 60 ] && [ "$((last - first))" -gt 100 ] ;; *) false ;; esac && ok \
    || bad "shot keeps no room for a header that scrolled away at 320 by 480" "want a 320 by 480 PNG with no blank row at its top, the outline's top and bottom edge over 100 rows apart, and the element's top (5 px under the outline's first row) within the first 60 px, got $got"

  u="$(shot_url "$K" "$(noted look-5.html Berry Sharp Serif dark)")"
  got="$(dom_look "$u")"
  [ "$got" = "Berry Sharp Serif dark" ] && ok || bad "shot URL selects the row's palette, style, type and scheme" "want Berry Sharp Serif dark on the html tag, got '$got' for $u"
  # The same link without static=1 opens the viewer, whose own document carries no look: the look the shell applies is read in its frame.
  live="${u/static=1&/}"
  got="$(PYTHONDONTWRITEBYTECODE=1 python3 - "$here" "$live" <<'PY' 2>&1 | tail -n 1
import sys
sys.path.insert(0, sys.argv[1])
import browser_lib
with browser_lib.browser(60) as b:
    frame = browser_lib.visit(b, sys.argv[2], 900, 700).frame()
    frame.wait("document.documentElement.hasAttribute('data-vd-palette')")
    print(frame.evaluate("['palette', 'style', 'type', 'scheme'].map(k => document.documentElement.getAttribute('data-vd-' + k) || '-').join(' ')"))
PY
)"
  [ "$live" != "$u" ] && [ "$got" = "Neutral Soft Sans light" ] && ok || bad "look parameters without static=1" "want the page's own Neutral Soft Sans light in the viewer's frame, got '$got' for $live"
  u="$(shot_url "$K" "$(noted look-authored.html Neutral Soft Sans light)")"
  got="$(dom_look "$u")"
  [ "$got" = "Neutral Soft Sans light" ] && ok || bad "row look over a look authored on the html tag" "want Neutral Soft Sans light on a page that authors Berry Sharp Serif dark, got '$got' for $u"
  u="$(shot_url "$K" "$(noted look-5.html Berry Soft Sans light 900 700 '' dark)")"
  got="$(dom_look "$u")"
  [ "$got" = "Berry Soft Sans dark" ] && ok || bad "shot draws the row's scheme field over the theme's last word" "posted with theme 'Berry light' and scheme dark: want Berry Soft Sans dark on the html tag, got '$got' for $u"
  bash "$here/../preview.sh" --docroot "$K" --stop >/dev/null 2>&1
else
  no_browser "shot in the row's look (the pixel sample, the look the shell applies from the URL)"
fi

echo "preview-feedback.sh tests: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
