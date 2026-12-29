#!/usr/bin/env bash
# Opens a built board from file:// in headless Chrome, presses "Pick this": the toast must say the pick was copied as a prompt, and the copy must hold it.
# Misses: the real system clipboard (writeText is stubbed to record), a board served over http (viewer.test.sh), browsers outside Chromium. SKIPs without a browser.
# Why, limits, history: rationale/derivations/plugin-design-kit.md § plugins/design-kit/scripts/__tests__/board-file-pick.test.sh
set -euo pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
export TMPDIR="$tmp" PYTHONDONTWRITEBYTECODE=1 XDG_CACHE_HOME="$tmp/.cache"
cat > "$tmp/spec.json" <<'JSON'
{"title":"Invoice inbox","brief":"Accountants triage 200 invoices a day","device":"desktop","boards":[
 {"title":"Dense table","tradeoff":"Fastest scan; weakest on phone","body":"<div class=\"dk-pad\"><h1>Inbox</h1></div>"},
 {"title":"Card queue","tradeoff":"One decision at a time","body":"<div class=\"dk-pad\"><h1>Next up</h1></div>"}
]}
JSON
python3 "$here/board-build.py" "$tmp/spec.json" --out "$tmp/board.html" >/dev/null 2>&1
rc=0
python3 -I - "$here" "$tmp/board.html" <<'PY' || rc=$?
import sys
here, board = sys.argv[1:3]
sys.path.insert(0, here + "/__tests__")
import browser_lib

STUB = "window.__copied = null; Object.defineProperty(navigator, 'clipboard', {value: {writeText: (t) => { window.__copied = t; return Promise.resolve(); }}});"
with browser_lib.browser() as b:
    tab = browser_lib.visit(b, "file://" + board, source=STUB)
    x, y = tab.at('[data-act="pick"]')
    tab.chrome.call("Input.dispatchMouseEvent", {"type": "mousePressed", "x": x, "y": y, "button": "left", "clickCount": 1}, tab.sid)
    tab.chrome.call("Input.dispatchMouseEvent", {"type": "mouseReleased", "x": x, "y": y, "button": "left", "clickCount": 1}, tab.sid)
    toast = tab.wait("document.getElementById('dk-toast').textContent.includes('Picked')", 5) and tab.evaluate("document.getElementById('dk-toast').textContent")
    copied = tab.wait("window.__copied", 5) or ""
    if "copied it as a prompt" not in (toast or ""):
        print("FAIL: a pick on a file:// board should say it copied the pick as a prompt, got toast %r" % toast); sys.exit(1)
    if not copied.startswith("From the design board"):
        print("FAIL: a pick on a file:// board should copy the prompt, clipboard holds %r" % copied); sys.exit(1)
PY
case "$rc" in 0) echo "PASS board-file-pick.test.sh" ;; 4) echo "PASS board-file-pick.test.sh (no browser: nothing ran)" ;; *) exit 1 ;; esac
