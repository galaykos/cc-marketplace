#!/usr/bin/env bash
# Drives hooks/auto-bundle.sh (PostToolUse) and hooks/version-cut.sh (Stop) with the payload the host sends: an edit under artifacts/.src/<folder>/ rebuilds the slug without a version and marks it changed; writes elsewhere bundle nothing; a failing, busy or overdue bundle keeps every file and gives one line; the slug and entry-file rules, every slug whose ledger source lies in the folder rebuilt from its own source, a source gone from the folder rebuilding the folder's own slug from its entry (recorded at the cut, a folder whose name slugifies to the slug too, with no warning of the gone source) and no other slug, never from an entry another slug's ledger holds, a slug another source holds left with one line, a deadline that only lowers; one python process, no server, no browser for a page with no fence, one workshop entry per slug, under 5 s; an index.tsx edit compiled through a stub esbuild, its first error line, a give-up during a slow compile with no process or temp folder left, a SIGTERM that ends the hook the same way during a compile and during a render, a render cut by its share of the deadline that kills the browser at once and rebuilds the page with its fences as code, one the deadline would cut that starts no browser, and a fenced page rebuilt with no browser left running, a kept fence's diagram: line escaped; at the turn's end one version per slug this session changed, none when the bytes equal the newest, another session's or an unreadable mark left, an explicit bundle at once, no python with no mark, a cut that fails told in one systemMessage with the mark kept; a linked ledger never read, moved aside by the rebuild; the off switch; malformed input exits 0.
# Misses: the host itself (the matcher and the 30 s timeout in hooks.json are read only by the host); a page slower than the common fixture; a real esbuild (a stub stands in).
# Why, limits, history: rationale/derivations/plugin-design-kit.md § plugins/design-kit/scripts/__tests__/auto-bundle.test.sh
set -euo pipefail
unset CLAUDE_PROJECT_DIR CC_DESIGN_KIT_AUTO_BUNDLE CLAUDE_PLUGIN_OPTION_CC_DESIGN_KIT_AUTO_BUNDLE DESIGN_KIT_DIR DESIGN_KIT_ESBUILD DESIGN_KIT_ESBUILD_S DESIGN_KIT_MERMAID_JS DESIGN_KIT_RENDER_S
here="$(cd "$(dirname "$0")/../.." && pwd)"; hook="$here/hooks/auto-bundle.sh"; export CLAUDE_PLUGIN_ROOT="$here"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
proj="$tmp/proj"; mkdir -p "$proj"; git -C "$proj" init -q
dk="$proj/.cc-artifacts/design-kit"; out="$dk/artifacts"; src="$out/.src"
fail() { echo "FAIL: $*"; exit 1; }

post() { # post <Write|Edit|MultiEdit|Bash> <file_path or command> [<session, default S-A>]
  python3 -I -c 'import json, sys
tool, arg, sid, tmp, proj = sys.argv[1:6]
given = {"Write": {"file_path": arg, "content": "x"}, "Edit": {"file_path": arg, "old_string": "a", "new_string": "b"},
         "MultiEdit": {"file_path": arg, "edits": [{"old_string": "a", "new_string": "b"}]}, "Bash": {"command": arg}}[tool]
print(json.dumps({"session_id": sid, "transcript_path": tmp + "/t.jsonl", "cwd": proj, "hook_event_name": "PostToolUse",
                  "tool_name": tool, "tool_input": given, "tool_response": {}}))' "$1" "$2" "${3:-S-A}" "$tmp" "$proj"
}
vers() { python3 -I -c 'import json, sys
try:
    ledger = json.load(open(sys.argv[1]))
except FileNotFoundError:
    sys.exit(0)
print(" ".join(str(e["v"]) for e in ledger["versions"]))' "$out/$1.versions.json"; }
mark() { python3 -I -c 'import json, sys
try:
    raw = open(sys.argv[1], "rb").read()
except FileNotFoundError:
    print("none")
    sys.exit(0)
try:
    print(json.loads(raw)["session"])
except (ValueError, KeyError, TypeError):
    print("bad")' "$out/.versions/$1.changed"; }
bundle() { python3 -I "$here/scripts/artifact-bundle.py" "$src/$1" --name "$2" --out-dir "$out" >/dev/null; }
hold() { # hold <slug> <seconds>: a background holder of the slug's lock; held_pid names it
  rm -f "$tmp/held"
  python3 -I -c 'import fcntl, os, sys, time
os.makedirs(os.path.dirname(sys.argv[1]), exist_ok=True)
fd = os.open(sys.argv[1], os.O_RDWR | os.O_CREAT, 0o600)
fcntl.flock(fd, fcntl.LOCK_EX)
open(sys.argv[2], "w").close()
time.sleep(float(sys.argv[3]))' "$out/.versions/$1.lock" "$tmp/held" "$2" &
  held_pid=$!
  local n=0; while [ ! -e "$tmp/held" ]; do n=$((n + 1)); [ "$n" -lt 200 ] || fail "the lock holder never started"; sleep 0.05; done
}
release() { kill "$held_pid" 2>/dev/null || true; wait "$held_pid" 2>/dev/null || true; }
now() { python3 -I -c 'import time; print(time.monotonic())'; }
sums() { python3 -I -c 'import hashlib, os, sys
for p in sys.argv[1:]:
    print(p, hashlib.sha256(open(p, "rb").read()).hexdigest() if os.path.isfile(p) else "none")' "$@"; }
listing() { python3 -I -c 'import os, sys
for top, dirs, files in os.walk(sys.argv[1]):
    dirs.sort()
    for name in sorted(dirs + files):
        st = os.lstat(os.path.join(top, name))
        print(os.path.join(top, name), st.st_size, st.st_mtime_ns)' "$1"; }
page() { printf '<!doctype html><html><head><title>Deal</title><link rel="stylesheet" href="css/a.css"></head><body><h1>%s</h1><img src="img/hero.png" alt=""><script src="app.js"></script></body></html>\n' "$1" > "$src/deal/index.html"; }

# a: the common page, rebuilt live (v0+, then v1+ once bundled), no version added, the mark naming the session
mkdir -p "$src/deal/css" "$src/deal/img"
printf 'body{color:#123456}' > "$src/deal/css/a.css"
printf 'console.log("deal")' > "$src/deal/app.js"
python3 -I -c 'import os, sys; open(sys.argv[1], "wb").write(b"\x89PNG\r\n\x1a\n" + os.urandom(64 * 1024))' "$src/deal/img/hero.png"
page "First body"
o="$(post Write "$src/deal/index.html" | bash "$hook")"
[ -z "$o" ] || fail "a rebuild spoke: $o"
grep -q 'color:#123456' "$out/deal.html" || fail "the css is not inlined in deal.html"
grep -q 'content="deal v0+ ' "$out/deal.html" || fail "deal.html is not stamped deal v0+: $(grep -o 'design-kit-artifact[^>]*' "$out/deal.html" || true)"
[ -z "$(vers deal)" ] || fail "a live rebuild added a ledger entry: $(vers deal)"
[ -z "$(ls "$out/.versions/deal/" 2>/dev/null || true)" ] || fail "a live rebuild wrote under .versions/deal/: $(ls "$out/.versions/deal/")"
[ "$(mark deal)" = S-A ] || fail "the mark after a live rebuild: $(mark deal)"
bundle deal deal
[ "$(vers deal)" = 1 ] || fail "a bundle after the live rebuild: versions $(vers deal)"
[ "$(mark deal)" = none ] || fail "a bundle left the mark: $(mark deal)"
page "Second body"
o="$(post Edit "$src/deal/index.html" | bash "$hook")"
[ -z "$o" ] || fail "a rebuild spoke: $o"
grep -q 'content="deal v1+ ' "$out/deal.html" || fail "deal.html is not stamped deal v1+"
grep -q 'Second body' "$out/deal.html" || fail "deal.html does not hold the edit"
[ "$(vers deal)" = 1 ] || fail "an edit added a version: $(vers deal)"
[ "$(mark deal)" = S-A ] || fail "the mark after an edit: $(mark deal)"
echo "ok: an edit under .src rebuilds the artifact without a version and marks it changed"

# b: back to v1's source: v1's bytes are put back and the mark goes
page "First body"
post MultiEdit "$src/deal/index.html" | bash "$hook" >/dev/null
cmp -s "$out/deal.html" "$out/.versions/deal/v1.html" || fail "an edit back to v1's source did not put v1's bytes back"
[ "$(mark deal)" = none ] || fail "an edit back to v1's source left the mark: $(mark deal)"
echo "ok: an edit back to the newest version's bytes puts them back and clears the mark"

# c
for tool in Write Edit MultiEdit; do
  page "Body by $tool"
  post "$tool" "$src/deal/index.html" | bash "$hook" >/dev/null
  grep -q "Body by $tool" "$out/deal.html" || fail "$tool did not rebuild deal.html"
done
echo "ok: Write, Edit and MultiEdit each rebuild"

# d: every write that is not under artifacts/.src/<folder>/, and a Bash call
mkdir -p "$dk/boards" "$proj/src" "$proj/.cc-artifacts/taskmaster/artifacts/.src/deal" "$proj/sub/.cc-artifacts/design-kit/artifacts/.src/deal" "$tmp/elsewhere"
for f in "$dk/boards/x.html" "$proj/src/index.html" "$proj/.cc-artifacts/taskmaster/artifacts/.src/deal/index.html" "$proj/sub/.cc-artifacts/design-kit/artifacts/.src/deal/index.html" "$tmp/elsewhere/index.html" "$src/loose.html"; do
  printf '<!doctype html><title>x</title><p>elsewhere</p>\n' > "$f"
done
ln -s "$tmp/elsewhere" "$src/away"
before="$(listing "$out")"
for f in "$dk/boards/x.html" "$proj/src/index.html" "$proj/.cc-artifacts/taskmaster/artifacts/.src/deal/index.html" "$proj/sub/.cc-artifacts/design-kit/artifacts/.src/deal/index.html" "$src/deal/../../../boards/x.html" "$src/away/index.html" "$src/loose.html"; do
  o="$(post Write "$f" | bash "$hook")"
  [ -z "$o" ] || fail "a write of $f spoke: $o"
done
o="$(post Bash "printf x > $src/deal/index.html" | bash "$hook")"
[ -z "$o" ] || fail "a Bash call spoke: $o"
[ "$(listing "$out")" = "$before" ] || fail "a write elsewhere changed artifacts/: $(diff <(printf '%s\n' "$before") <(listing "$out") || true)"
echo "ok: a write elsewhere bundles nothing"

# e
mkdir -p "$src/My Page" "$src/Q4 Report"
printf '<!doctype html><html><head><title>Launch</title></head><body><p>launch one</p></body></html>\n' > "$src/My Page/page.html"
bundle "My Page" launch
printf '<!doctype html><html><head><title>Launch</title></head><body><p>launch two</p></body></html>\n' > "$src/My Page/page.html"
post Edit "$src/My Page/page.html" | bash "$hook" >/dev/null
grep -q 'launch two' "$out/launch.html" || fail "an edit of .src/My Page/ did not rebuild launch.html"
[ "$(mark launch)" = S-A ] || fail "the mark of launch: $(mark launch)"
[ ! -e "$out/my-page.html" ] || fail "an edit of .src/My Page/ wrote my-page.html beside its ledger's slug"
printf '<!doctype html><html><head><title>Q4</title></head><body><p>q4</p></body></html>\n' > "$src/Q4 Report/index.html"
post Write "$src/Q4 Report/index.html" | bash "$hook" >/dev/null
grep -q '<p>q4</p>' "$out/q4-report.html" 2>/dev/null || fail "a write in .src/Q4 Report/ did not make q4-report.html"
echo "ok: the slug comes from the ledger whose source lies in the folder, else the folder name"

# f
mkdir -p "$src/notes" "$src/two" "$src/bare"
printf '# Notes heading\n\nsome text\n' > "$src/notes/notes.md"
post Write "$src/notes/notes.md" | bash "$hook" >/dev/null
grep -q '<h1>Notes heading</h1>' "$out/notes.html" 2>/dev/null || fail "a lone .md did not become notes.html"
printf '<p>a</p>\n' > "$src/two/a.html"; printf '<p>b</p>\n' > "$src/two/b.html"; printf 'p{}\n' > "$src/bare/style.css"
o="$(post Write "$src/two/a.html" | bash "$hook")"; [ -z "$o" ] || fail "two pages and no index spoke: $o"
o="$(post Write "$src/bare/style.css" | bash "$hook")"; [ -z "$o" ] || fail "a folder with no page spoke: $o"
[ ! -e "$out/two.html" ] && [ ! -e "$out/bare.html" ] || fail "a folder with no single entry was bundled"
echo "ok: the entry is index.html, else the only .html or .md, and none is skipped silently"

# g: a source that is not UTF-8
before="$(sums "$out/deal.html" "$out/deal.versions.json"; listing "$out/.versions")"
printf '<!doctype html><html><head><title>Deal</title></head><body><p>caf\xe9</p></body></html>\n' > "$src/deal/index.html"
rc=0; o="$(post Write "$src/deal/index.html" | bash "$hook")" || rc=$?
[ "$rc" = 0 ] || fail "a source that fails to bundle: exit $rc"
[ "$(printf '%s\n' "$o" | wc -l | tr -d ' ')" = 1 ] || fail "a source that fails to bundle: not one line: $o"
printf '%s' "$o" | python3 -I -c 'import json, sys
d = json.loads(sys.stdin.read())["hookSpecificOutput"]
assert d["hookEventName"] == "PostToolUse", d
assert d["additionalContext"].startswith("design-kit: deal did not rebuild: "), d
assert "not valid UTF-8" in d["additionalContext"], d' || fail "the failure line: $o"
[ "$(sums "$out/deal.html" "$out/deal.versions.json"; listing "$out/.versions")" = "$before" ] || fail "a source that fails to bundle changed the artifact, the ledger or .versions/"
echo "ok: a source that fails to bundle keeps the artifact and says so in one line"

# h: a held lock, then the hook's own deadline, both lowered
page "Held body"
before="$(sums "$out/deal.html")"
hold deal 3
o="$(post Edit "$src/deal/index.html" | DESIGN_KIT_LOCK_WAIT=0.5 bash "$hook")"
release
case "$o" in *"another bundle or restore of deal is running"*) ;; *) fail "a held lock: $o" ;; esac
[ "$(printf '%s\n' "$o" | wc -l | tr -d ' ')" = 1 ] || fail "a held lock: not one line: $o"
[ "$(sums "$out/deal.html")" = "$before" ] || fail "a held lock changed deal.html"
echo "ok: a held lock gives the busy line"
hold deal 4
post Edit "$src/deal/index.html" > "$tmp/p.json"
t0="$(now)"
o="$(DESIGN_KIT_LOCK_WAIT=10 DESIGN_KIT_HOOK_DEADLINE=1 bash "$hook" < "$tmp/p.json")"
t1="$(now)"
release
python3 -I -c 'import sys; sys.exit(float(sys.argv[2]) - float(sys.argv[1]) >= 3.0)' "$t0" "$t1" || fail "the hook took 3 s or more past a 1 s deadline"
case "$o" in *"gave up after 1 s"*) ;; *) fail "the deadline: $o" ;; esac
[ "$(sums "$out/deal.html")" = "$before" ] || fail "a bundle past its deadline changed deal.html"
echo "ok: the hook gives up at its deadline with one line"

# i
whole="$(post Write "$src/deal/index.html")"
gone="$(printf '%s' "$whole" | python3 -I -c 'import json, sys; d = json.load(sys.stdin); d["cwd"] = sys.argv[1]; print(json.dumps(d))' "$tmp/removed")"
mkdir -p "$tmp/removed"; rmdir "$tmp/removed"
for input in "" "not json" "[]" '"x"' '{"tool_name":"Write"}' '{"tool_name":"Write","tool_input":{"file_path":7}}' "${whole%\}}" "$gone"; do
  rc=0; o="$(printf '%s' "$input" | bash "$hook")" || rc=$?
  [ "$rc" = 0 ] && [ -z "$o" ] || fail "malformed input ${input:0:60}: exit $rc, output $o"
done
echo "ok: malformed input exits 0 and says nothing"

# j: the hook's own process count, and nothing that serves or opens
mkdir -p "$tmp/bin"
cat > "$tmp/bin/python3" <<'EOF'
#!/bin/bash
printf '%s\n' "${*//$'\n'/ }" >> "$PY_LOG"
exec "$REAL_PY" "$@"
EOF
for b in xdg-open open chromium google-chrome; do printf '#!/bin/bash\necho "$0 $*" >> "$OPENED"\n' > "$tmp/bin/$b"; done
chmod +x "$tmp/bin/"*
post Write "$proj/src/index.html" | PATH="$tmp/bin:$PATH" PY_LOG="$tmp/py.log" REAL_PY="$(command -v python3)" OPENED="$tmp/opened" bash "$hook" >/dev/null
[ ! -e "$tmp/py.log" ] || fail "a write outside .src started python: $(cut -c1-120 "$tmp/py.log")"
page "Counted body"
post Edit "$src/deal/index.html" | PATH="$tmp/bin:$PATH" PY_LOG="$tmp/py.log" REAL_PY="$(command -v python3)" OPENED="$tmp/opened" bash "$hook" >/dev/null
grep -q 'Counted body' "$out/deal.html" || fail "the counted run did not rebuild"
[ "$(wc -l < "$tmp/py.log" | tr -d ' ')" = 1 ] || fail "one hook run started $(wc -l < "$tmp/py.log") python processes: $(cut -c1-120 "$tmp/py.log")"
[ ! -e "$tmp/opened" ] || fail "the hook ran an opener: $(cat "$tmp/opened")"
[ ! -e "$dk/.preview.pid" ] && [ ! -e "$dk/.preview.url" ] || fail "the hook started a server"
echo "ok: one python process, no server, no browser"

# compiles and renders: a stub esbuild, a browser that hangs and one that logs its start; every run's TMPDIR is $tmp/hook-tmpd, emptied first
py="$(command -v python3)"; ht="$tmp/hook-tmpd"; mkdir -p "$tmp/stub"
{ printf '#!%s\n' "$py"; cat <<'PY'; } > "$tmp/stub/esbuild"
import json, os, subprocess, sys, time
args = sys.argv[1:]
entry = next(a for a in args if not a.startswith("-"))
opt = lambda name: next(a.split("=", 1)[1] for a in args if a.startswith(name + "="))
mode = os.environ.get("STUB", "ok")
if mode == "fail":
    sys.stderr.buffer.write('first context\n\u2718 [ERROR] Could not resolve "./missing" \u202e\nlast context\n'.encode("utf-8"))
    sys.exit(1)
if mode == "slow":
    child = subprocess.Popen(["sleep", "30"])
    with open(os.environ["STUB_PID"] + ".tmp", "w") as fh:
        fh.write("%d %d" % (os.getpid(), child.pid))
    os.replace(os.environ["STUB_PID"] + ".tmp", os.environ["STUB_PID"])
    time.sleep(30)
with open(opt("--outfile"), "w") as fh:
    fh.write('document.getElementById("root").textContent = "stub-esbuild-marker";')
with open(opt("--metafile"), "w") as fh:
    json.dump({"inputs": {os.path.relpath(entry): {"bytes": 1, "imports": []}}, "outputs": {os.path.relpath(opt("--outfile")): {"imports": []}}}, fh)
PY
printf '#!/bin/sh\necho $$ > "$HANG_PID"\nexec sleep 600\n' > "$tmp/hang-browser"
printf '#!/bin/sh\necho "$0 $*" >> "$BROWSER_LOG"\nexit 1\n' > "$tmp/log-browser"
chmod +x "$tmp/stub/esbuild" "$tmp/hang-browser" "$tmp/log-browser"
hooked() { # hooked <payload file> [NAME=value ...]: the hook with TMPDIR an emptied $ht; $o, $rc and $secs hold its output, exit and seconds
  local p="$1" t0; shift
  rm -rf "$tmp/hook-tmpd"; mkdir "$tmp/hook-tmpd"
  t0="$(now)"; set +e; o="$(env TMPDIR="$ht" "$@" bash "$hook" < "$p")"; rc=$?; set -e
  secs="$(python3 -I -c 'import sys; print(float(sys.argv[2]) - float(sys.argv[1]))' "$t0" "$(now)")"
}
within() { python3 -I -c 'import sys; sys.exit(float(sys.argv[1]) >= float(sys.argv[2]))' "$secs" "$1"; }
said() { printf '%s' "$o" | python3 -I -c 'import json, sys; print(json.loads(sys.stdin.read())["hookSpecificOutput"]["additionalContext"])'; }
gone() { # gone <pid file>: no pid in it is alive within 3 s (a killed child is reaped a moment later); one still alive is killed
  local x alive
  for _ in $(seq 30); do
    alive=0; for x in $(cat "$1"); do kill -0 "$x" 2>/dev/null && alive=1; done
    [ "$alive" = 0 ] && return 0; sleep 0.1
  done
  kill -KILL $(cat "$1") 2>/dev/null || true
  return 1
}

# ad
mkdir -p "$src/tsxpage"; printf 'export {};\n' > "$src/tsxpage/index.tsx"
post Write "$src/tsxpage/index.tsx" > "$tmp/tsx.json"
hooked "$tmp/tsx.json" DESIGN_KIT_ESBUILD="$tmp/stub/esbuild"
[ "$rc" = 0 ] && [ -z "$o" ] || fail "an index.tsx edit: exit $rc, output $o"
grep -q 'stub-esbuild-marker' "$out/tsxpage.html" 2>/dev/null || fail "tsxpage.html does not hold the stub esbuild's bundle"
grep -q 'content="tsxpage v0+ ' "$out/tsxpage.html" || fail "tsxpage.html is not stamped tsxpage v0+: $(grep -o 'design-kit-artifact[^>]*' "$out/tsxpage.html" || true)"
[ "$(mark tsxpage)" = S-A ] || fail "the mark after an index.tsx edit: $(mark tsxpage)"
echo "ok: an edit of a .src folder's index.tsx rebuilds the page through the project's esbuild"

# ae
before="$(sums "$out/tsxpage.html")"
hooked "$tmp/tsx.json" DESIGN_KIT_ESBUILD="$tmp/stub/esbuild" STUB=fail
[ "$rc" = 0 ] && said | python3 -I -c 'import sys
d = sys.stdin.read()[:-1]
assert d == "design-kit: tsxpage did not rebuild: \u2718 [ERROR] Could not resolve \"./missing\" \\u202e", d
assert "\u202e" not in d and "last context" not in d, d' || fail "a failing compile: exit $rc, output $o"
[ "$(sums "$out/tsxpage.html")" = "$before" ] || fail "a failing compile changed tsxpage.html"
echo "ok: a failing compile gives esbuild's first error line, escaped"

# af
rm -f "$tmp/esb.pid"
hooked "$tmp/tsx.json" DESIGN_KIT_ESBUILD="$tmp/stub/esbuild" STUB=slow STUB_PID="$tmp/esb.pid" DESIGN_KIT_HOOK_DEADLINE=2
[ -s "$tmp/esb.pid" ] || fail "the slow stub esbuild never started: $o"
gone "$tmp/esb.pid" || fail "a give-up during a slow compile left esbuild running"
[ "$rc" = 0 ] && within 6 || fail "a give-up during a slow compile: exit $rc after $secs s"
[ "$(said)" = "design-kit: tsxpage did not rebuild: gave up after 2 s" ] || fail "a give-up during a slow compile: $o"
[ -z "$(ls -A "$ht")" ] || fail "a give-up during a slow compile left $(ls -A "$ht")"
[ "$(sums "$out/tsxpage.html")" = "$before" ] || fail "a give-up during a slow compile changed tsxpage.html"
echo "ok: a give-up during a slow compile leaves no esbuild process and no temp folder"

# ag: SIGTERM to the hook's python ends it as its deadline does
rm -f "$tmp/esb.pid"; rm -rf "$tmp/hook-tmpd"; mkdir "$tmp/hook-tmpd"
TMPDIR="$ht" DESIGN_KIT_ESBUILD="$tmp/stub/esbuild" STUB=slow STUB_PID="$tmp/esb.pid" bash "$hook" < "$tmp/tsx.json" > "$tmp/term.out" & hp=$!
for _ in $(seq 100); do [ -s "$tmp/esb.pid" ] && break; sleep 0.1; done
[ -s "$tmp/esb.pid" ] || { kill "$hp" 2>/dev/null; fail "the slow stub esbuild never started"; }
kill -TERM "$(ps -o ppid= -p "$(cut -d' ' -f1 "$tmp/esb.pid")" | tr -d ' ')"
set +e; wait "$hp"; rc=$?; set -e; o="$(cat "$tmp/term.out")"
gone "$tmp/esb.pid" || fail "SIGTERM during a compile left esbuild running"
[ "$rc" = 0 ] && [ "$(said)" = "design-kit: tsxpage did not rebuild: stopped by SIGTERM" ] || fail "SIGTERM during a compile: exit $rc, output $o"
[ -z "$(ls -A "$ht")" ] || fail "SIGTERM during a compile left $(ls -A "$ht")"
echo "ok: SIGTERM during a compile ends the hook with its line, no esbuild process and no temp folder"

# ah
mkdir -p "$src/fence"; printf '# Fence\n\n%s\nflowchart LR\n  a --> b\n%s\n' '```mermaid' '```' > "$src/fence/index.md"
post Write "$src/fence/index.md" > "$tmp/fence.json"
rm -f "$tmp/hang.pid" "$out/fence.html"
hooked "$tmp/fence.json" DESIGN_KIT_BROWSER="$tmp/hang-browser" HANG_PID="$tmp/hang.pid" DESIGN_KIT_HOOK_DEADLINE=3
[ -s "$tmp/hang.pid" ] || fail "the hanging browser never started: $o"
gone "$tmp/hang.pid" || fail "a render cut by its time left the browser running"
[ "$rc" = 0 ] && within 10 || fail "a render cut by its time: exit $rc after $secs s"
[ "$(said)" = "design-kit: fence rebuilt; diagram: not rendered (diagrams render at the next dk bundle)" ] || fail "a render cut by its time should rebuild and say so: $o"
grep -qF '<pre><code class="language-mermaid">' "$out/fence.html" 2>/dev/null && ! grep -q '<figure' "$out/fence.html" || fail "a render cut by its time did not rebuild fence.html with its fence as code"
! ls -A "$ht" | grep -E '^(dk-check-|dk-render-)' || fail "a render cut by its time left a temp folder"
echo "ok: a render cut by its share of the deadline kills the browser at once and rebuilds the page with its fences as code, leaving no browser process and no temp folder"

# ak: SIGTERM to the hook's python during a render ends it as its deadline does
rm -f "$tmp/hang.pid"; rm -rf "$tmp/hook-tmpd"; mkdir "$tmp/hook-tmpd"
TMPDIR="$ht" DESIGN_KIT_BROWSER="$tmp/hang-browser" HANG_PID="$tmp/hang.pid" bash "$hook" < "$tmp/fence.json" > "$tmp/term.out" & hp=$!
for _ in $(seq 100); do [ -s "$tmp/hang.pid" ] && break; sleep 0.1; done
[ -s "$tmp/hang.pid" ] || { kill "$hp" 2>/dev/null; fail "the hanging browser never started"; }
kill -TERM "$(ps -o ppid= -p "$(cat "$tmp/hang.pid")" | tr -d ' ')"
set +e; wait "$hp"; rc=$?; set -e; o="$(cat "$tmp/term.out")"
gone "$tmp/hang.pid" || fail "SIGTERM during a render left the browser running"
[ "$rc" = 0 ] && [ "$(said)" = "design-kit: fence did not rebuild: stopped by SIGTERM" ] || fail "SIGTERM during a render: exit $rc, output $o"
[ -z "$(ls -A "$ht")" ] || fail "SIGTERM during a render left $(ls -A "$ht")"
echo "ok: SIGTERM during a render ends the hook with its line, no browser process and no temp folder"

# ai
rm -f "$tmp/browser.log" "$out/fence.html"
hooked "$tmp/fence.json" DESIGN_KIT_BROWSER="$tmp/log-browser" BROWSER_LOG="$tmp/browser.log" DESIGN_KIT_HOOK_DEADLINE=2
[ "$rc" = 0 ] && [ "$(said)" = "design-kit: fence rebuilt; diagram: not rendered (diagrams render at the next dk bundle)" ] || fail "a render the deadline would cut: exit $rc, output $o"
grep -qF '<pre><code class="language-mermaid">' "$out/fence.html" 2>/dev/null && ! grep -q '<figure' "$out/fence.html" || fail "a render the deadline would cut did not rebuild fence.html with its fence as code"
[ ! -e "$tmp/browser.log" ] || fail "a render the deadline would cut started a browser: $(cat "$tmp/browser.log")"
echo "ok: a render the deadline would cut rebuilds the page with its fences as code and says they render at the next dk bundle"

# aj
if ! bash "$here/scripts/board-export.sh" --which >/dev/null 2>&1; then
  [ "${DESIGN_KIT_REQUIRE_BROWSER:-}" != 1 ] || fail "no Chromium-family browser found (DESIGN_KIT_REQUIRE_BROWSER=1)"
  echo "SKIP: no Chromium-family browser — a fenced page was rebuilt with its fence kept as code only"
else
  cat > "$tmp/stub-mermaid.js" <<'JS'
window.mermaid = {initialize(c) {}, render(id, src) { return Promise.resolve({svg: '<svg id="' + id + '"><text>ok</text></svg>'}); }};
JS
  hooked "$tmp/fence.json" DESIGN_KIT_MERMAID_JS="$tmp/stub-mermaid.js"
  [ "$rc" = 0 ] && [ -z "$o" ] || fail "a fenced page with a browser: exit $rc, output $o"
  [ "$(grep -o '<figure class="diagram">' "$out/fence.html" | wc -l | tr -d ' ')" = 1 ] || fail "fence.html does not hold one diagram figure"
  for _ in $(seq 30); do pgrep -f -- "--user-data-dir=$ht/dk-check-" >/dev/null || break; sleep 0.1; done
  ! pgrep -f -- "--user-data-dir=$ht/dk-check-" >/dev/null || fail "a fenced page left its browser running: $(pgrep -af -- "--user-data-dir=$ht/dk-check-" | cut -c1-200)"
  [ -z "$(ls -A "$ht")" ] || fail "a fenced page left $(ls -A "$ht")"
  echo "ok: a page with a fence rebuilds with its diagram and leaves no browser running"
  printf '%s\n' 'window.mermaid = {initialize(c) {}, render(id, src) { return Promise.reject(new Error("bad\u202e diagram")); }};' > "$tmp/bad-mermaid.js"
  hooked "$tmp/fence.json" DESIGN_KIT_MERMAID_JS="$tmp/bad-mermaid.js"
  [ "$rc" = 0 ] && said | python3 -I -c 'import sys
d = sys.stdin.read()[:-1]
assert d == "design-kit: fence rebuilt; diagram: 1 not rendered (mermaid: bad\\u202e diagram)" and "\u202e" not in d, d' || fail "a diagram line holding page text: exit $rc, output $o"
  echo "ok: the hook's diagram: line holds page text with hidden characters escaped"
fi

# k
printf '{"artifacts": [{"slug": "deal", "version": 1}, {"slug": "other", "version": 3}, {"slug": "deal", "version": 1}]}' > "$dk/workshop.json"
for body in "Workshop one" "Workshop two"; do page "$body"; post Edit "$src/deal/index.html" | bash "$hook" >/dev/null; done
python3 -I -c 'import json, sys
arts = json.load(open(sys.argv[1]))["artifacts"]
deal = [a for a in arts if a.get("slug") == "deal"]
assert len(deal) == 1 and "version" in deal[0] and "changed" in deal[0], arts
assert [a for a in arts if a.get("slug") == "other"] == [{"slug": "other", "version": 3}], arts' "$dk/workshop.json" || fail "the workshop entries: $(cat "$dk/workshop.json")"
echo "ok: one workshop entry per slug"

# l
page "Timed body"
post Edit "$src/deal/index.html" > "$tmp/p.json"
t0="$(now)"; bash "$hook" < "$tmp/p.json" >/dev/null; t1="$(now)"
grep -q 'Timed body' "$out/deal.html" || fail "the timed run did not rebuild"
python3 -I -c 'import sys; sys.exit(float(sys.argv[2]) - float(sys.argv[1]) >= 5.0)' "$t0" "$t1" || fail "a common page took 5 s or more"
echo "ok: a common page rebuilds within 5 s"

# m
before="$(sums "$out/deal.html" "$out/.versions/deal.changed")"
page "Off body"
post Edit "$src/deal/index.html" S-OFF > "$tmp/p.json"
CC_DESIGN_KIT_AUTO_BUNDLE=off bash "$hook" < "$tmp/p.json" >/dev/null
[ "$(sums "$out/deal.html" "$out/.versions/deal.changed")" = "$before" ] || fail "CC_DESIGN_KIT_AUTO_BUNDLE=off rebuilt"
CLAUDE_PLUGIN_OPTION_CC_DESIGN_KIT_AUTO_BUNDLE=false bash "$hook" < "$tmp/p.json" >/dev/null
[ "$(sums "$out/deal.html" "$out/.versions/deal.changed")" = "$before" ] || fail "the option set to false rebuilt"
echo "ok: the off switch and the option rebuild nothing"

# n
mkdir -p "$tmp/shadow"; for mod in json re signal; do printf 'raise SystemExit("the project %s.py ran")\n' "$mod" > "$tmp/shadow/$mod.py"; done
page "Shadowed body"
(cd "$tmp/shadow" && post Edit "$src/deal/index.html" | bash "$hook" >/dev/null)
grep -q 'Shadowed body' "$out/deal.html" || fail "a json.py, re.py or signal.py in the hook's folder stopped the rebuild"
echo "ok: a project's own json.py does not stand in for the stdlib's"

# o: the mark's order around the artifact, seen through an artifact whose rename fails (a folder in its place)
rm -f "$out/deal.html" "$out/.versions/deal.changed"; mkdir -p "$out/deal.html/x"
page "Order body"
o="$(post Edit "$src/deal/index.html" S-ORDER | bash "$hook")"
case "$o" in *"design-kit: deal did not rebuild: "*) ;; *) fail "an artifact that cannot be written: $o" ;; esac
[ "$(mark deal)" = S-ORDER ] || fail "the mark was not set before the artifact: $(mark deal)"
page "First body"
post Edit "$src/deal/index.html" | bash "$hook" >/dev/null
[ "$(mark deal)" = S-ORDER ] || fail "the mark was cleared before v1's bytes were put back: $(mark deal)"
rm -rf "$out/deal.html"
post Edit "$src/deal/index.html" | bash "$hook" >/dev/null
cmp -s "$out/deal.html" "$out/.versions/deal/v1.html" && [ "$(mark deal)" = none ] || fail "v1's source did not put v1 back and clear the mark once the artifact could be written"
echo "ok: the mark is set before the artifact and cleared after it"

# the end-of-turn cut: hooks/version-cut.sh at Stop
cuthook="$here/hooks/version-cut.sh"
stop() { printf '{"session_id":"%s","transcript_path":"%s","cwd":"%s","permission_mode":"default","hook_event_name":"Stop","stop_hook_active":false}' "${1:-S-A}" "$tmp/t.jsonl" "$proj"; }
endturn() { # endturn <session>: the Stop hook as that session, which must exit 0 and print nothing
  local rc=0 o
  o="$(stop "$1" | bash "$cuthook")" || rc=$?
  [ "$rc" = 0 ] && [ -z "$o" ] || fail "the Stop hook as $1: exit $rc, output $o"
}
tpage() { printf '<!doctype html><html><head><title>Turn</title></head><body><p>%s</p></body></html>\n' "$1" > "$src/turn/index.html"; }
turn() { tpage "$1"; post Edit "$src/turn/index.html" "${2:-S-A}" | bash "$hook" >/dev/null; }
mkdir -p "$src/turn"
tpage "Turn zero"
bundle turn turn

# p
for n in 1 2 3 4 5; do turn "Turn body $n"; done
[ "$(vers turn)" = 1 ] || fail "five edits added a version: $(vers turn)"
endturn S-A
[ "$(vers turn)" = "1 2" ] || fail "five edits and a Stop: versions $(vers turn)"
[ "$(mark turn)" = none ] || fail "the cut left the mark: $(mark turn)"
cmp -s "$out/turn.html" "$out/.versions/turn/v2.html" || fail "turn.html is not v2's bytes"
grep -q 'Turn body 5' "$out/.versions/turn/v2.html" || fail "v2 does not hold the fifth edit"
[ -d "$out/.versions/turn/v2.src" ] || fail "v2 keeps no source copy"
echo "ok: five edits in a turn make one version"

# q
turn "Turn body 6"
turn "Turn body 5"
[ "$(mark turn)" = none ] || fail "an edit back to v2's source left the mark: $(mark turn)"
endturn S-A
[ "$(vers turn)" = "1 2" ] || fail "a turn back to v2's bytes added a version: $(vers turn)"
printf '{"session": "S-A", "date": "2026-11-27T00:00:00+00:00"}' > "$out/.versions/turn.changed"
endturn S-A
[ "$(vers turn)" = "1 2" ] && [ "$(mark turn)" = none ] || fail "a mark over v2's bytes: versions $(vers turn), mark $(mark turn)"
echo "ok: a turn that leaves the bytes at the newest version adds none and clears the mark"

# r
turn "Turn body S-B" S-B
[ "$(mark turn)" = S-B ] || fail "an edit as S-B: mark $(mark turn)"
endturn S-A
[ "$(vers turn)" = "1 2" ] && [ "$(mark turn)" = S-B ] || fail "S-A's Stop over S-B's mark: versions $(vers turn), mark $(mark turn)"
endturn S-B
[ "$(vers turn)" = "1 2 3" ] && [ "$(mark turn)" = none ] || fail "S-B's Stop: versions $(vers turn), mark $(mark turn)"
echo "ok: another session's change is not cut"

# s
printf garbage > "$out/.versions/turn.changed"
endturn S-A
[ "$(vers turn)" = "1 2 3" ] && [ "$(mark turn)" = bad ] || fail "a mark that does not parse: versions $(vers turn), mark $(mark turn)"
bundle turn turn
[ "$(mark turn)" = none ] || fail "a bundle left a mark that does not parse: $(mark turn)"
echo "ok: a mark that does not parse is cut by no session and the next bundle clears it"

# t
turn "Turn body t"
bundle turn turn
[ "$(vers turn)" = "1 2 3 4" ] && [ "$(mark turn)" = none ] || fail "an explicit bundle after an edit: versions $(vers turn), mark $(mark turn)"
endturn S-A
[ "$(vers turn)" = "1 2 3 4" ] || fail "the Stop after an explicit bundle added a version: $(vers turn)"
echo "ok: an explicit bundle cuts at once and the turn's end adds none"

# u: run in the project, so an input without a cwd still finds the mark and reaches python
turn "Turn body u"
for input in "" "not json" "[]" "{}" '{"session_id":7}' '{"session_id":""}'; do
  rc=0; o="$(cd "$proj" && printf '%s' "$input" | bash "$cuthook")" || rc=$?
  [ "$rc" = 0 ] && [ -z "$o" ] || fail "the Stop hook on input '$input': exit $rc, output $o"
done
[ "$(vers turn)" = "1 2 3 4" ] && [ "$(mark turn)" = S-A ] || fail "an input without a session id cut: versions $(vers turn), mark $(mark turn)"
hold turn 3
DESIGN_KIT_LOCK_WAIT=0.5 endturn S-A
release
[ "$(vers turn)" = "1 2 3 4" ] && [ "$(mark turn)" = S-A ] || fail "a held lock: versions $(vers turn), mark $(mark turn)"
endturn S-A
[ "$(vers turn)" = "1 2 3 4 5" ] && [ "$(mark turn)" = none ] || fail "the Stop once the lock was let go: versions $(vers turn), mark $(mark turn)"
echo "ok: the Stop hook exits 0 on every input, prints nothing and never blocks"

# v
! compgen -G "$out/.versions/*.changed" >/dev/null || fail "marks left: $(compgen -G "$out/.versions/*.changed")"
: > "$tmp/py.log"
stop S-A | PATH="$tmp/bin:$PATH" PY_LOG="$tmp/py.log" REAL_PY="$(command -v python3)" bash "$cuthook" >/dev/null
[ ! -s "$tmp/py.log" ] || fail "with no mark the Stop hook started python: $(cut -c1-120 "$tmp/py.log")"
echo "ok: with no mark the Stop hook starts no python"

# w
turn "Turn body w"
CC_DESIGN_KIT_AUTO_BUNDLE=off endturn S-A
CLAUDE_PLUGIN_OPTION_CC_DESIGN_KIT_AUTO_BUNDLE=false endturn S-A
[ "$(vers turn)" = "1 2 3 4 5" ] && [ "$(mark turn)" = S-A ] || fail "the off switch or the option cut: versions $(vers turn), mark $(mark turn)"
endturn S-A
[ "$(vers turn)" = "1 2 3 4 5 6" ] || fail "the Stop after the off switch: versions $(vers turn)"
echo "ok: the off switch and the option cut nothing at the turn's end"

# x
turn "Turn body x"
o="$(python3 -I "$here/scripts/versions.py" cut "$out" turn --session S-B)"
[ "$o" = '{"cut": false}' ] && [ "$(vers turn)" = "1 2 3 4 5 6" ] || fail "versions.py cut --session S-B over S-A's mark: $o, versions $(vers turn)"
o="$(python3 -I "$here/scripts/versions.py" cut "$out" turn --session S-A)"
[ "$o" = '{"version": 7, "unchanged": false}' ] && [ "$(vers turn)" = "1 2 3 4 5 6 7" ] || fail "versions.py cut --session S-A: $o, versions $(vers turn)"
[ "$(mark turn)" = none ] || fail "versions.py cut left the mark: $(mark turn)"
rc=0; python3 -I "$here/scripts/versions.py" cut "$out" "Bad Slug" >/dev/null 2>&1 || rc=$?
[ "$rc" = 2 ] || fail "versions.py cut of a bad slug: exit $rc"
echo "ok: versions.py cut cuts only the named session's mark"

# y: a cut that keeps failing (here a .versions/<slug>/ it cannot write) is told in one systemMessage, the hook still exits 0 and the mark waits for the next turn's end; a busy lock stays silent (u)
if [ "$(id -u)" = 0 ]; then
  echo "SKIP: as root a folder cannot be made unwritable"
else
  turn "Turn body y"
  chmod 555 "$out/.versions/turn"; rc=0; o="$(stop S-A | bash "$cuthook")" || rc=$?; chmod 755 "$out/.versions/turn"
  [ "$rc" = 0 ] || fail "a cut that failed: exit $rc"
  printf '%s' "$o" | python3 -I -c 'import json, sys
raw = sys.stdin.read()
said = json.loads(raw)
want = "design-kit: could not cut a version of turn: "
msg = said.get("systemMessage", "")
assert "\n" not in raw and list(said) == ["systemMessage"] and msg.startswith(want) and "Permission denied" in msg and "\n" not in msg and len(msg) <= len(want) + 300, said' \
    || fail "a cut that failed should give one systemMessage naming the slug and its error: $o"
  [ "$(vers turn)" = "1 2 3 4 5 6 7" ] && [ "$(mark turn)" = S-A ] || fail "a failed cut: versions $(vers turn), mark $(mark turn)"
  endturn S-A
  [ "$(vers turn)" = "1 2 3 4 5 6 7 8" ] || fail "the Stop once the folder was writable: versions $(vers turn)"
  echo "ok: a cut that fails is told in one systemMessage, exits 0 and keeps the mark for the next turn's end"
fi

# y: two bundled pages in one folder, each rebuilt from its own ledger source; a failing one gets its own line
mkdir -p "$src/site"
spage() { printf '<!doctype html><html><head><title>Site</title><link rel="stylesheet" href="style.css"></head><body><p>%s</p></body></html>\n' "$2" > "$src/site/$1"; }
printf 'p{color:#0a0a0a}' > "$src/site/style.css"
spage index.html "Index one"; spage about.html "About one"
bundle site site; bundle site/about.html about
spage index.html "Index two"; spage about.html "About two"
o="$(post Edit "$src/site/about.html" | bash "$hook")"
[ -z "$o" ] || fail "an edit of about.html spoke: $o"
grep -q 'About two' "$out/about.html" && ! grep -q 'Index' "$out/about.html" || fail "about.html is not about.html's own page: $(grep -o '<p>[^<]*</p>' "$out/about.html" || true)"
grep -q 'Index two' "$out/site.html" || fail "site.html is not index.html's page: $(grep -o '<p>[^<]*</p>' "$out/site.html" || true)"
[ "$(mark about)" = S-A ] && [ "$(mark site)" = S-A ] || fail "the marks after an edit of about.html: about $(mark about), site $(mark site)"
printf 'p{color:#0b0b0b}' > "$src/site/style.css"
post Edit "$src/site/style.css" | bash "$hook" >/dev/null
grep -q 'color:#0b0b0b' "$out/about.html" && grep -q 'About two' "$out/about.html" || fail "an edit of style.css did not rebuild about.html from about.html"
grep -q 'color:#0b0b0b' "$out/site.html" && grep -q 'Index two' "$out/site.html" || fail "an edit of style.css did not rebuild site.html from index.html"
python3 -I -c 'import json, sys
arts = json.load(open(sys.argv[1]))["artifacts"]
assert sorted(a["slug"] for a in arts if a.get("slug") in ("about", "site")) == ["about", "site"], arts' "$dk/workshop.json" || fail "the workshop entries of about and site: $(cat "$dk/workshop.json")"
printf '<!doctype html><html><head><title>Site</title></head><body><p>caf\xe9</p></body></html>\n' > "$src/site/about.html"
spage index.html "Index three"
o="$(post Edit "$src/site/about.html" | bash "$hook")"
[ "$(printf '%s\n' "$o" | wc -l | tr -d ' ')" = 1 ] || fail "a failing page beside another: not one line: $o"
printf '%s' "$o" | python3 -I -c 'import json, sys
d = json.loads(sys.stdin.read())["hookSpecificOutput"]["additionalContext"]
assert d.startswith("design-kit: about did not rebuild: ") and "not valid UTF-8" in d and "\n" not in d, d' || fail "a failing page beside another: $o"
grep -q 'Index three' "$out/site.html" || fail "a failing about.html stopped the rebuild of site.html"
echo "ok: every slug whose ledger source lies in the folder is rebuilt from its own source"

# z: a slug bundled from outside .src/, then a .src/ folder, its name holding a space, that slugifies to it
mkdir -p "$proj/docs" "$src/my report"
printf '<!doctype html><html><head><title>Report</title></head><body><p>report from docs</p></body></html>\n' > "$proj/docs/my-report.html"
python3 -I "$here/scripts/artifact-bundle.py" "$proj/docs/my-report.html" --out-dir "$out" >/dev/null
printf '<!doctype html><html><head><title>Other</title></head><body><p>an unrelated page</p></body></html>\n' > "$src/my report/index.html"
before="$(sums "$out/my-report.html" "$out/my-report.versions.json")"
o="$(post Write "$src/my report/index.html" | bash "$hook")"
[ "$(sums "$out/my-report.html" "$out/my-report.versions.json")" = "$before" ] || fail "a write in .src/my report/ changed my-report.html or its ledger"
[ "$(mark my-report)" = none ] || fail "a write in .src/my report/ marked my-report: $(mark my-report)"
[ "$(printf '%s\n' "$o" | wc -l | tr -d ' ')" = 1 ] || fail "a write in .src/my report/: not one line: $o"
printf '%s' "$o" | python3 -I -c 'import json, os, shlex, sys
d = json.loads(sys.stdin.read())["hookSpecificOutput"]["additionalContext"]
want = "design-kit: my-report did not rebuild: slug \"my-report\" already holds versions of %s; bundle this folder with dk.sh bundle %s --name <another slug>" % (os.path.realpath(sys.argv[1]), shlex.quote(os.path.realpath(sys.argv[2])))
assert d == want, (d, want)' "$proj/docs/my-report.html" "$src/my report" || fail "the line of a write in .src/my report/: $o"
echo "ok: an edit never takes over a slug bundled from another source"

# aa: the deadline the hook arms, seen through a python3 that logs each signal.alarm
mkdir -p "$tmp/alarm"
cat > "$tmp/alarm/python3" <<'EOF'
#!/bin/bash
if [ "${2:-}" = -c ]; then
  set -- "$1" -c 'import os, signal
_alarm = signal.alarm
signal.alarm = lambda n: (open(os.environ["ALARM_LOG"], "a").write("%d\n" % n), _alarm(n))[1]
'"$3" "${@:4}"
fi
exec "$REAL_PY" "$@"
EOF
chmod +x "$tmp/alarm/python3"
page "Deadline body"
post Edit "$src/deal/index.html" | PATH="$tmp/alarm:$PATH" REAL_PY="$(command -v python3)" ALARM_LOG="$tmp/alarm.log" DESIGN_KIT_HOOK_DEADLINE=60 bash "$hook" >/dev/null
grep -q 'Deadline body' "$out/deal.html" || fail "the run with DESIGN_KIT_HOOK_DEADLINE=60 did not rebuild"
[ "$(head -n 1 "$tmp/alarm.log" 2>/dev/null || true)" = 28 ] || fail "DESIGN_KIT_HOOK_DEADLINE=60 armed: $(cat "$tmp/alarm.log" 2>/dev/null || echo nothing)"
echo "ok: the hook deadline only lowers"

# ab: a slug bundled from .src/foo/page.html beside an unrelated .src/page/, edited and cut at the turn's end
mkdir -p "$src/foo" "$src/page"
printf '<!doctype html><html><head><title>Foo</title></head><body><p>foo one</p></body></html>\n' > "$src/foo/page.html"
python3 -I "$here/scripts/artifact-bundle.py" "$src/foo" --out-dir "$out" >/dev/null
printf '<!doctype html><html><head><title>Other</title></head><body><p>an unrelated folder</p></body></html>\n' > "$src/page/index.html"
before="$(listing "$src/page")"
printf '<!doctype html><html><head><title>Foo</title></head><body><p>foo two</p></body></html>\n' > "$src/foo/page.html"
post Edit "$src/foo/page.html" | bash "$hook" >/dev/null
[ "$(mark page)" = S-A ] || fail "an edit of .src/foo/page.html: mark $(mark page)"
endturn S-A
[ "$(vers page)" = "1 2" ] && grep -q 'foo two' "$out/.versions/page/v2.html" || fail "the cut of page: versions $(vers page)"
python3 -I -c 'import json, os, sys
sys.exit(json.load(open(sys.argv[1]))["source"] != os.path.realpath(sys.argv[2]))' "$out/page.versions.json" "$src/foo/page.html" || fail "the cut rewrote the ledger's source: $(cat "$out/page.versions.json")"
[ ! -e "$out/.versions/page/v2.src" ] || fail "v2 kept a copy of a folder that is not .src/page/'s source: $(ls "$out/.versions/page/v2.src")"
[ "$(listing "$src/page")" = "$before" ] || fail "the cut changed .src/page/"
echo "ok: the end-of-turn cut keeps the ledger's own source folder"

# ac: a ledger that is a link is never read: the source it names neither holds a slug nor picks one, and the rebuild moves the link aside
mkdir -p "$src/lk" "$tmp/lk.out"
printf '{"slug": "lk", "source": "%s", "versions": []}\n' "$tmp/lk.out/dk-hook-secret/index.html" > "$tmp/lk.out/lk.json"
printf '{"slug": "hj", "source": "%s", "versions": []}\n' "$src/lk/index.html" > "$tmp/lk.out/hj.json"
kept="$(sums "$tmp/lk.out/lk.json" "$tmp/lk.out/hj.json")"
ln -s "$tmp/lk.out/lk.json" "$out/lk.versions.json"
printf '<!doctype html><html><head><title>Lk</title></head><body><p>lk one</p></body></html>\n' > "$src/lk/index.html"
o="$(post Write "$src/lk/index.html" | bash "$hook")"
[ -z "$o" ] || fail "a linked ledger's source was read: $o"
grep -q 'lk one' "$out/lk.html" || fail "a linked ledger stopped the rebuild of lk.html"
[ -L "$out/lk.versions.json.bad" ] && [ ! -L "$out/lk.versions.json" ] && ! grep -qF dk-hook-secret "$out/lk.versions.json" 2>/dev/null \
  || fail "the rebuild did not move the linked ledger aside: $(ls -l "$out" | grep lk.versions)"
ln -s "$tmp/lk.out/hj.json" "$out/hj.versions.json"
printf '<!doctype html><html><head><title>Lk</title></head><body><p>lk two</p></body></html>\n' > "$src/lk/index.html"
o="$(post Edit "$src/lk/index.html" | bash "$hook")"
[ -z "$o" ] || fail "an edit beside a linked ledger spoke: $o"
[ ! -e "$out/hj.html" ] && grep -q 'lk two' "$out/lk.html" || fail "a linked ledger whose source lies in .src/lk/ took the rebuild: hj.html $(ls "$out/hj.html" 2>/dev/null || echo none)"
[ "$(sums "$tmp/lk.out/lk.json" "$tmp/lk.out/hj.json")" = "$kept" ] || fail "a file a linked ledger names was changed"
echo "ok: a ledger that is a link is never read, and the rebuild moves it aside"

# al: a ledger source gone from its folder, replaced by another entry: the folder's own slug rebuilds from that entry and the cut records it; a slug of another name whose source went is left alone
mkdir -p "$src/swap"
printf '<!doctype html><html><head><title>Swap</title></head><body><p>swap one</p></body></html>\n' > "$src/swap/index.html"
printf '<!doctype html><html><head><title>Side</title></head><body><p>side one</p></body></html>\n' > "$src/swap/side.html"
bundle swap swap; bundle swap/side.html swap-side
rm "$src/swap/index.html" "$src/swap/side.html"
printf '# Swap two\n\nfrom markdown\n' > "$src/swap/index.md"
before="$(sums "$out/swap-side.html" "$out/swap-side.versions.json")"
o="$(post Write "$src/swap/index.md" S-SWAP | bash "$hook")"
[ -z "$o" ] || fail "an edit after the ledger's source was replaced spoke: $o"
grep -q '<h1>Swap two</h1>' "$out/swap.html" || fail "swap.html was not rebuilt from index.md: $(grep -o '<p>[^<]*</p>' "$out/swap.html" || true)"
[ "$(mark swap)" = S-SWAP ] || fail "the mark of swap after its source was replaced: $(mark swap)"
[ "$(sums "$out/swap-side.html" "$out/swap-side.versions.json")" = "$before" ] && [ "$(mark swap-side)" = none ] || fail "swap-side, whose source went from .src/swap/, was rebuilt from the folder"
endturn S-SWAP
[ "$(vers swap)" = "1 2" ] && grep -q '<h1>Swap two</h1>' "$out/.versions/swap/v2.html" || fail "the cut of swap: versions $(vers swap)"
python3 -I -c 'import json, os, sys
sys.exit(json.load(open(sys.argv[1]))["source"] != os.path.realpath(sys.argv[2]))' "$out/swap.versions.json" "$src/swap/index.md" || fail "the cut kept the gone source: $(cat "$out/swap.versions.json")"
echo "ok: a ledger source replaced in its own folder rebuilds that folder's slug from its new entry, which the cut records"
# the folder's entry is another slug's source: the folder's own slug keeps its artifact with its line, and its cut keeps its own source
mkdir -p "$src/pair"
ppage() { printf '<!doctype html><html><head><title>Pair</title></head><body><p>%s</p></body></html>\n' "$2" > "$src/pair/$1"; }
ppage index.html "pair one"; ppage side.html "side one"
bundle pair pair; bundle pair/side.html pair-side
ppage index.html "pair two"
post Edit "$src/pair/index.html" S-PAIR | bash "$hook" >/dev/null
rm "$src/pair/index.html"; ppage side.html "side two"
before="$(sums "$out/pair.html")"
o="$(post Edit "$src/pair/side.html" S-PAIR | bash "$hook")"
said | python3 -I -c 'import os, sys
d = sys.stdin.read()[:-1]
want = "design-kit: pair did not rebuild: no such file: %s" % os.path.realpath(sys.argv[1])
assert d == want, (d, want)' "$src/pair/index.html" || fail "an edit of side.html, the source of pair-side, with pair's source gone: $o"
[ "$(sums "$out/pair.html")" = "$before" ] || fail "pair.html became another slug's page: $(grep -o '<p>[^<]*</p>' "$out/pair.html" || true)"
grep -q 'side two' "$out/pair-side.html" && [ "$(mark pair-side)" = S-PAIR ] || fail "pair-side was not rebuilt from side.html: mark $(mark pair-side)"
endturn S-PAIR
[ "$(vers pair)" = "1 2" ] && [ "$(vers pair-side)" = "1 2" ] || fail "the cut: pair $(vers pair), pair-side $(vers pair-side)"
python3 -I -c 'import json, os, sys
sys.exit(json.load(open(sys.argv[1]))["source"] != os.path.realpath(sys.argv[2]))' "$out/pair.versions.json" "$src/pair/index.html" || fail "the cut pointed pair at another slug's source: $(cat "$out/pair.versions.json")"
echo "ok: a folder entry another slug's ledger holds never stands in for a gone source, at the edit or at the cut"

# am: a folder whose name slugifies to its slug (.src/Year End/ is year-end): its gone source is replaced at the cut by its new entry, and the cut does not warn of the gone one
mkdir -p "$src/Year End"
printf '<!doctype html><html><head><title>Year</title></head><body><p>year one</p></body></html>\n' > "$src/Year End/index.html"
python3 -I "$here/scripts/artifact-bundle.py" "$src/Year End" --out-dir "$out" > /dev/null
[ "$(vers year-end)" = 1 ] || fail "the bundle of .src/Year End/: versions $(vers year-end)"
rm "$src/Year End/index.html"; printf '# Year two\n\nfrom markdown\n' > "$src/Year End/index.md"
o="$(post Write "$src/Year End/index.md" S-YE | bash "$hook")"
[ -z "$o" ] && [ "$(mark year-end)" = S-YE ] || fail "an edit of .src/Year End/index.md after its source went: output $o, mark $(mark year-end)"
o="$(python3 -I "$here/scripts/versions.py" cut "$out" year-end --session S-YE 2>&1)"
[ "$o" = '{"version": 2, "unchanged": false}' ] || fail "the cut of year-end should cut v2 and warn of no gone source: $o"
python3 -I -c 'import json, os, sys
sys.exit(json.load(open(sys.argv[1]))["source"] != os.path.realpath(sys.argv[2]))' "$out/year-end.versions.json" "$src/Year End/index.md" || fail "the cut of year-end kept the gone source: $(cat "$out/year-end.versions.json")"
echo "ok: a folder named other than its slug (.src/Year End/) has its gone source replaced at the cut by its entry, with no warning of the gone one"

echo "PASS auto-bundle.test.sh"
