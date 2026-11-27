#!/usr/bin/env bash
# Drives hooks/auto-bundle.sh (PostToolUse) with the payload the host sends: an edit under artifacts/.src/<folder>/ rebuilds the slug without a version and marks it changed; writes elsewhere bundle nothing; a failing, busy or overdue bundle keeps every file and gives one line; the slug and entry-file rules; one python process, no server, no browser, one workshop entry per slug, under 5 s; the off switch; malformed input exits 0.
# Misses: the host itself (the matcher and the 30 s timeout in hooks.json are read only by the host); a page slower than the common fixture.
# Why, limits, history: rationale/derivations/plugin-design-kit.md § plugins/design-kit/scripts/__tests__/auto-bundle.test.sh
set -euo pipefail
unset CLAUDE_PROJECT_DIR CC_DESIGN_KIT_AUTO_BUNDLE CLAUDE_PLUGIN_OPTION_CC_DESIGN_KIT_AUTO_BUNDLE DESIGN_KIT_DIR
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

echo "PASS auto-bundle.test.sh"
