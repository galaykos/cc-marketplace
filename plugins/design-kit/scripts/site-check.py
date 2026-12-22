#!/usr/bin/env python3
"""site-check.py — dk check --site <base-url>: the site's same-origin pages (a crawl, or --pages) at each width, in a headless Chromium and in Firefox and WebKit when a Playwright that has them resolves (site-engines.mjs), each scrolled through first (site-check.js); one contact sheet per page.
Fails on HTTP >= 400, a console error or uncaught exception, a same-origin 4xx/5xx, not exactly one h1, a page that scrolls sideways, a broken internal link or #anchor, axe-core WCAG 2.1 AA serious or critical. Exit 0 clean, 1 failures, 2 not fully measured (the notes say what was not), or a first redirect to another host.
Misses: what site-check.js misses; a redirect by script to another origin (one page); pages no link reaches, or past --max-pages; states behind a click, a hover, a form or a sign-in (the browser has no cookies); a page below its first 16000 px on the sheet.
Why, limits, history: rationale/derivations/plugin-design-kit.md § plugins/design-kit/scripts/site-check.py
"""
import argparse
import base64
import concurrent.futures
import html
import importlib.util
import json
import math
import os
import pathlib
import re
import shutil
import signal
import subprocess
import sys
import tempfile
import time
import urllib.error
import urllib.request
from urllib.parse import unquote, urljoin, urlsplit, urlunsplit

HERE = os.path.dirname(os.path.abspath(__file__))
_spec = importlib.util.spec_from_file_location("dkcheck", os.path.join(HERE, "render-check.py"))
rc = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(rc)
rc.NO_NETWORK = []  # a site loads its own fonts and CDNs, as a visitor's browser does; dk check <page> keeps its seal

with open(os.path.join(HERE, "site-check.js"), encoding="utf-8") as _fh:
    PROBE = _fh.read()

WIDTHS = "1440,768,390"
MAX_PAGES = 30
_RUN = os.environ.get("DESIGN_KIT_SITE_RUN_S", "")
RUN_S = int(_RUN) if _RUN.isdigit() and int(_RUN) > 0 else 3600
RESERVE_S = min(120, RUN_S / 30)  # the crawl queues no page with less left than this
ENGINES_MIN_S = min(60, RUN_S / 60)  # Firefox and WebKit get at least this however late Chromium ends
rc.TOTAL_S = RUN_S  # a deadline's TimeoutError names this run's limit, not dk check's
LOAD_S = 30  # a dev server compiles a page on its first request
PROBE_S = 90  # the scroll-through, then axe-core
SHOT_CAP = 16000  # px of page height drawn: a browser captures 16384 at most
SHEET_W = 1560  # about what one image shows uncut when Read
LINK_CHECKS = 400
WORLD = "design-kit-site-check"
HTML_TYPES = ("text/html", "application/xhtml+xml")
NOT_PAGE = re.compile(r"\.(pdf|png|jpe?g|gif|svg|webp|avif|ico|zip|gz|xml|json|txt|csv|mp4|webm|mp3|wav|css|m?js|woff2?|ttf|otf|rss|atom)$", re.I)
ID_ATTR = re.compile(r"""\b(?:id|name)\s*=\s*["']?([^"'\s>]+)""", re.I)


def die(msg):
    print("dk check --site: " + msg, file=sys.stderr)
    sys.exit(2)


def page_url(u):
    p = urlsplit(u)
    return urlunsplit((p.scheme, p.netloc.lower(), p.path or "/", p.query, ""))


def path_of(u):
    p = urlsplit(u)
    return (p.path or "/") + ("?" + p.query if p.query else "")


def ours(u, origin):
    p = urlsplit(u)
    return p.scheme in ("http", "https") and "%s://%s" % (p.scheme, p.netloc.lower()) == origin


def fetch(url, body=False):
    """(status, body, error, final URL) of a HEAD, or a GET when body is wanted or HEAD is refused; redirects followed."""
    req = urllib.request.Request(url, method="GET" if body else "HEAD", headers={"User-Agent": "design-kit site-check"})
    try:
        with urllib.request.urlopen(req, timeout=15) as r:
            return r.status, r.read(4_000_000).decode("utf-8", "replace") if body else None, None, r.url
    except urllib.error.HTTPError as e:
        return fetch(url, True) if not body and e.code in (405, 501) else (e.code, None, None, e.url)
    except (urllib.error.URLError, OSError, ValueError) as e:
        return None, None, str(getattr(e, "reason", e))[:200], url


def engines(project):
    """(the Playwright engines beside Chromium that can run, why the others cannot)."""
    if not shutil.which("node"):
        return [], "Firefox and WebKit not checked: no node on PATH"
    try:
        r = subprocess.run(["node", os.path.join(HERE, "site-engines.mjs"), "--which", project], capture_output=True, text=True, timeout=60)
        got = json.loads(r.stdout.strip().splitlines()[-1])
    except (OSError, subprocess.SubprocessError, ValueError, IndexError):
        return [], "Firefox and WebKit not checked: site-engines.mjs --which gave no answer"
    found = [e for e in got.get("engines", []) if e in ("firefox", "webkit")]
    if got.get("why"):
        return found, "Firefox and WebKit not checked: %s; this check installs nothing" % str(got["why"])[:300]
    missing = [e for e in got.get("missing", []) if e in ("firefox", "webkit")]
    return found, ("%s not checked: %s has no browser for it (npx playwright install %s); this check installs nothing"
                   % (" and ".join(missing), got.get("via", "Playwright"), " ".join(missing))) if missing else None


def session_events(ch, sid, tid, origin, own):
    """The console errors, uncaught exceptions and same-origin 4xx/5xx the browser saw on one tab, the document's own status, and the status of a failed document."""
    out = {"console": [], "exceptions": [], "failed": [], "doc_status": None}
    for e in ch.events:
        if e.get("sessionId") != sid:
            continue
        name, p = e["method"], e.get("params") or {}
        if own and (p.get("executionContextId") == own or (p.get("exceptionDetails") or {}).get("executionContextId") == own):
            continue
        if name == "Network.responseReceived":
            r = p.get("response") or {}
            u, st = str(r.get("url", "")), r.get("status")
            if p.get("type") == "Document" and p.get("frameId") == tid:
                out["doc_status"] = st
            elif isinstance(st, int) and st >= 400 and ours(u, origin):
                out["failed"].append("HTTP %d %s" % (st, path_of(u)))
        elif name == "Runtime.exceptionThrown":
            d = p.get("exceptionDetails") or {}
            out["exceptions"].append(str((d.get("exception") or {}).get("description") or d.get("text") or "exception").split("\n")[0][:300])
        elif name == "Runtime.consoleAPICalled" and p.get("type") in ("error", "assert"):
            words = [str(a.get("value") if "value" in a else (a.get("description") or a.get("type", ""))).split("\n")[0] for a in p.get("args", [])]
            out["console"].append((" ".join(words) or "console.error()")[:300])
        elif name == "Log.entryAdded":
            en = p.get("entry") or {}
            # network, javascript and console-api errors repeat the response, exception and console events above
            if en.get("level") == "error" and en.get("source") not in ("network", "javascript", "console-api"):
                out["console"].append(str(en.get("text", ""))[:300])
    return out


def capture(ch, sid, w, h, probe, path):
    """The page from its top, up to SHOT_CAP tall, and up to twice the viewport wide when it scrolls sideways: (width, height) drawn."""
    tall = probe.get("height") if isinstance(probe.get("height"), (int, float)) else h
    wide = probe.get("scrollWidth") if probe.get("sideways") and isinstance(probe.get("scrollWidth"), (int, float)) else w
    cw, chh = int(min(max(w, wide), 2 * w)), int(min(max(h, tall), SHOT_CAP))
    png = ch.call("Page.captureScreenshot", {"format": "png", "captureBeyondViewport": True,
                                             "clip": {"x": 0, "y": 0, "width": cw, "height": chh, "scale": 1}}, sid, 60)
    with open(path, "wb") as fh:
        fh.write(base64.b64decode(png["data"]))
    return cw, chh


def measure(ch, url, w, axe, origin, shot):
    """One page at one width in Chromium: the run's record, with an error when it could not be measured."""
    run = {"engine": "chromium", "width": w}
    tid = sid = own = None
    h = rc.height_for(w)
    try:
        tid, sid = ch.open(w, h)
        nav = ch.call("Page.navigate", {"url": url}, sid, LOAD_S)
        if nav.get("errorText"):
            run["error"] = "the browser could not open it: %s" % nav["errorText"]
            return run
        if not ch.wait_for(sid, "Page.loadEventFired", LOAD_S):
            run["slow"] = "no load event in %d s" % LOAD_S
        own = ch.call("Page.createIsolatedWorld", {"frameId": nav.get("frameId") or tid, "worldName": WORLD}, sid, LOAD_S)["executionContextId"]
        if axe:
            ch.evaluate(sid, axe, 30, own)
        probe = ch.evaluate(sid, PROBE, PROBE_S, own)
        if not isinstance(probe, dict):
            run["error"] = "the page gave the probe no answer"
            return run
        run["probe"] = probe
        if str(probe.get("type", "")) in HTML_TYPES:
            try:
                run["drawn"] = capture(ch, sid, w, h, probe, shot)
                run["shot"] = shot
            except (TimeoutError, RuntimeError) as exc:
                if time.monotonic() >= ch.deadline:
                    raise
                run["shot_error"] = str(exc)[:200]
    except TimeoutError as exc:
        if time.monotonic() >= ch.deadline:
            raise
        run["error"] = "timed out: %s" % exc
    except RuntimeError as exc:
        run["error"] = "the probe stopped: %s" % str(exc)[:200]
    finally:
        if sid:
            run.update(session_events(ch, sid, tid, origin, own))
        ch.close_target(tid, sid)
    return run


def other_engines(found, project, pages, widths, axe_path, raw, deadline, notes):
    """(runs, cut): cut is true when the run's limit stopped the engines. site-engines.mjs over the pages Chromium measured, one record per page, width and engine, an engine that could not start a note.
    Past the run's deadline: the records printed so far are kept, node's group gets a TERM (Playwright then closes its browsers) and a KILL 5 s later.
    A browser Playwright started sits in a group of its own, so one still open after that KILL is left running."""
    spec = os.path.join(raw, "engines.json")
    with open(spec, "w", encoding="utf-8") as fh:
        json.dump({"project": project, "engines": found, "pages": pages, "widths": widths, "heights": {str(w): rc.height_for(w) for w in widths},
                   "probe": os.path.join(HERE, "site-check.js"), "axe": axe_path, "raw": raw, "load_ms": LOAD_S * 1000, "cap": SHOT_CAP}, fh)
    proc = subprocess.Popen(["node", os.path.join(HERE, "site-engines.mjs"), "--run", spec], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL,
                            text=True, start_new_session=True)
    cut = False
    try:
        out, _ = proc.communicate(timeout=max(ENGINES_MIN_S, deadline - time.monotonic()))
    except subprocess.TimeoutExpired as exc:
        cut = True
        # Only what came before the TERM: Playwright's TERM handler closes the browsers, and the page in flight reports that as its error.
        out = (exc.output or b"").decode("utf-8", "replace")
        notes.append("%s stopped at the run's %d s limit: what %s measured before it is reported" % (" and ".join(found), RUN_S, "they" if len(found) > 1 else "it"))
        os.killpg(proc.pid, signal.SIGTERM)
        try:
            proc.communicate(timeout=5)
        except subprocess.TimeoutExpired:
            os.killpg(proc.pid, signal.SIGKILL)
            proc.communicate()
    finally:
        if proc.poll() is None:
            os.killpg(proc.pid, signal.SIGKILL)
            proc.wait()
    runs = []
    for line in out.splitlines():
        try:
            r = json.loads(line)
        except ValueError:
            continue
        if isinstance(r, dict) and r.get("engine") in found:
            if r.get("unstarted"):
                notes.append("%s not checked: it could not start (%s)" % (r["engine"], str(r["unstarted"])[:300]))
            else:
                runs.append(r)
    return runs, cut


def run_failures(run, multi):
    """(key, check, text) of each failure one run shows."""
    at = "%s %d" % (run["engine"], run["width"]) if multi else str(run["width"])
    out = []
    if run.get("error"):
        return [("load", "load", run["error"], at)]
    probe = run.get("probe") or {}
    status = run.get("status") or run.get("doc_status") or probe.get("status")
    if isinstance(status, int) and status >= 400:
        out.append(("status", "status", "HTTP %d" % status, at))
    for x in run.get("exceptions", []):
        out.append(("exception " + x, "exception", x, at))
    for x in run.get("console", []):
        out.append(("console " + x, "console", x, at))
    for x in run.get("failed", []):
        out.append(("request " + x, "request", x, at))
    if str(probe.get("type", "")) not in HTML_TYPES:
        return out
    h1 = probe.get("h1") or {}
    if h1.get("count") != 1:
        out.append(("h1 %s" % h1.get("count"), "h1", "%s h1 elements, want 1%s" % (h1.get("count"), (": " + ", ".join('"%s"' % t for t in h1.get("texts", []))) if h1.get("texts") else ""), at))
    if probe.get("sideways"):
        wide = probe.get("wide") or []
        first = wide[0]["selector"] if wide else ""
        named = "; ".join("%s ends at %s px, %s wide%s" % (x.get("selector"), x.get("right"), x.get("width"), ' ("%s")' % x["text"] if x.get("text") else "") for x in wide[:3])
        out.append(("overflow " + first, "overflow", "scrolls sideways by %d px at %d px; widest: %s" % (probe.get("scrollWidth", 0) - probe.get("width", 0), probe.get("width", 0), named or "no element found"), at))
    for v in probe.get("axe") or []:
        out.append(("axe " + str(v.get("id")), "axe." + str(v.get("id")), "%s (%s, %s element%s: %s)" % (v.get("help"), v.get("impact"), v.get("count"), "" if v.get("count") == 1 else "s", ", ".join(v.get("targets", []))), at))
    return out


def merged(failures):
    """Failures merged on their key, each with every label it was seen at, in first-seen order."""
    keep = {}
    for key, check, text, at in failures:
        f = keep.setdefault(key, {"check": check, "text": text, "at": []})
        if at not in f["at"]:
            f["at"].append(at)
    return list(keep.values())


def ids_of(url, pages, cache):
    """The ids and names on a page: what the browser found when it measured it, else what its HTML says."""
    key = page_url(url)
    if key in pages:
        return pages[key]["ids"]
    if key not in cache:
        _, body, _, _ = fetch(key, True)
        cache[key] = set(ID_ATTR.findall(body or ""))
    return cache[key]


def check_links(pages, origin, notes):
    """Broken internal links and #anchors, per page: a link's target answered >= 400 or not at all, or holds no element with the fragment's id."""
    statuses = {k: p["status"] for k, p in pages.items()}
    targets = sorted({page_url(link) for p in pages.values() for link in p["links"]} - set(statuses))
    if len(targets) > LINK_CHECKS:
        notes.append("%d linked URLs were not checked: a run checks %d" % (len(targets) - LINK_CHECKS, LINK_CHECKS))
        targets = targets[:LINK_CHECKS]
    with concurrent.futures.ThreadPoolExecutor(8) as pool:
        for t, (st, _, err, _) in zip(targets, pool.map(fetch, targets)):
            statuses[t] = st if st else "no answer (%s)" % err
    cache = {}
    for key, p in pages.items():
        for link in sorted(p["links"]):
            target = page_url(link)
            st = statuses.get(target)
            if st is None:
                continue
            if not isinstance(st, int) or st >= 400:
                p["failures"].append({"check": "link", "text": "%s: %s" % (path_of(link), "HTTP %d" % st if isinstance(st, int) else st), "at": []})
                continue
            frag = unquote(urlsplit(link).fragment)
            if frag and frag.lower() != "top" and frag not in ids_of(target, pages, cache):
                p["failures"].append({"check": "anchor", "text": "%s: no element with id %s" % (path_of(link) + "#" + urlsplit(link).fragment, json.dumps(frag)), "at": []})


def slug(u, used):
    p = urlsplit(u)
    s = re.sub(r"[^A-Za-z0-9._-]+", "-", p.path.strip("/")).strip("-") or "index"
    if p.query:
        s += "-" + re.sub(r"[^A-Za-z0-9]+", "-", p.query)[:40].strip("-")
    s, n = s[:80], 2
    base = s
    while s in used:
        s, n = "%s-%d" % (base, n), n + 1
    used.add(s)
    return s


def tags(failures, at):
    """Short names of the failures seen at one label, for the sheet."""
    names = []
    for f in failures:
        if at in f["at"] or not f["at"]:
            n = "axe" if f["check"].startswith("axe.") else f["check"]
            if n not in names:
                names.append(n)
    return names


def compose(ch, raw, title, bands, path):
    """One PNG: a band per engine, the widths side by side in it, each capture cut into slices laid left to right at one scale; a red line marks the viewport's right edge when a page scrolls sideways."""
    gap, ggap, pad, head, top = 6, 18, 10, 34, 26
    sheet_h = 1000 if len(bands) == 1 else 1500
    band_h = (sheet_h - top - pad - len(bands) * (head + pad)) / len(bands)
    scale = 1.0
    while scale > 0.02:
        fits = True
        for _, row in bands:
            total = 2 * pad + ggap * (len(row) - 1)
            for s in row:
                k = max(1, math.ceil(s["h"] * scale / band_h))
                total += k * s["w"] * scale + (k - 1) * gap
            fits = fits and total <= SHEET_W
        if fits:
            break
        scale *= 0.95
    parts, y, used_w = [], top, 0
    for name, row in bands:
        x = pad
        for s in row:
            sw, sh = s["w"] * scale, s["h"] * scale
            k = max(1, math.ceil(sh / band_h))
            gw = k * sw + (k - 1) * gap
            bad = s["tags"]
            parts.append('<div class="l" style="left:%.1fpx;top:%.1fpx;width:%.1fpx">%s%d px%s</div>' % (
                x, y, max(gw, 60), html.escape(name + " ") if name else "", s["width"],
                ('<br><b>' + html.escape(", ".join(bad)) + '</b>') if bad else '<br><i>clean</i>'))
            for i in range(k):
                hh = min(band_h, sh - i * band_h)
                edge = '<div class="v" style="left:%.1fpx"></div>' % (s["width"] * scale) if s["w"] > s["width"] else ""
                parts.append('<div class="s" style="left:%.1fpx;top:%.1fpx;width:%.1fpx;height:%.1fpx"><img src="%s" style="width:%.1fpx;height:%.1fpx;margin-top:%.1fpx">%s</div>' % (
                    x + i * (sw + gap), y + head, sw, hh, html.escape(os.path.basename(s["png"])), sw, sh, -i * band_h, edge))
            x += gw + ggap
        used_w = max(used_w, x - ggap + pad)
        y += head + min(band_h, max(s["h"] * scale for s in row)) + pad
    w, h = int(max(used_w, 480)), int(y)
    doc = ('<!doctype html><meta charset="utf-8"><style>html,body{margin:0;background:#ececec;font:12px/1.25 system-ui,sans-serif;color:#222}'
           '.t{position:absolute;left:%dpx;top:6px;font-weight:600;font-size:13px;white-space:nowrap}'
           '.l{position:absolute;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;font-weight:600}.l b{color:#c00}.l i{color:#287a3e;font-style:normal}'
           '.s{position:absolute;overflow:hidden;background:#fff;outline:1px solid #b8b8b8}.s img{display:block}'
           '.v{position:absolute;top:0;bottom:0;width:2px;background:#e00}</style><div class="t">%s</div>%s') % (pad, html.escape(title), "".join(parts))
    sheet = os.path.join(raw, "sheet.html")
    with open(sheet, "w", encoding="utf-8") as fh:
        fh.write(doc)
    tid = sid = None
    try:
        tid, sid = ch.open(w, h)
        ch.call("Page.navigate", {"url": pathlib.Path(sheet).as_uri()}, sid)
        ch.wait_for(sid, "Page.loadEventFired", 30)
        ch.evaluate(sid, "Promise.all(Array.from(document.images, (i) => i.decode().catch(() => 0))).then(() => new Promise((r) => requestAnimationFrame(() => requestAnimationFrame(r)))).then(() => 1)", 30)
        png = ch.call("Page.captureScreenshot", {"format": "png", "clip": {"x": 0, "y": 0, "width": w, "height": h, "scale": 1}}, sid, 60)
        with open(path, "wb") as fh:
            fh.write(base64.b64decode(png["data"]))
    finally:
        ch.close_target(tid, sid)


def main(argv=None):
    started = time.monotonic()
    ap = argparse.ArgumentParser(prog="dk check", description="Every same-origin page of a site at each width: failures, one contact sheet per page.")
    ap.add_argument("--site", required=True, help="the base URL; the crawl starts there and stays on its origin")
    ap.add_argument("--pages", help="comma-separated paths or URLs to check instead of a crawl")
    ap.add_argument("--max-pages", type=int, default=MAX_PAGES, help="the crawl's cap (default %d)" % MAX_PAGES)
    ap.add_argument("--widths", default=WIDTHS, help="comma-separated px (default %s)" % WIDTHS)
    ap.add_argument("--out", help="the output folder (default .cc-artifacts/design-kit/.checks/site-<timestamp>, which the preview server does not serve)")
    a = ap.parse_args(argv)
    base = a.site.strip()
    if urlsplit(base).scheme not in ("http", "https") or not urlsplit(base).netloc:
        die("--site takes an http(s):// URL (got %s)" % base)
    origin = "%s://%s" % (urlsplit(base).scheme, urlsplit(base).netloc.lower())
    if not 1 <= a.max_pages <= 500:
        die("--max-pages takes 1 to 500")
    widths = rc.widths_of(a.widths)
    paths = [p.strip() for p in a.pages.split(",") if p.strip()] if a.pages else None
    if a.pages and not paths:
        die("--pages takes paths or URLs on %s (got none)" % origin)
    out = a.out
    exe, _ = rc.find_browser()
    if not exe:
        die(rc.NO_BROWSER + "; not measured")
    status, _, err, landed = fetch(base)
    if status is None:
        die("%s did not answer (%s); not measured" % (base, err))
    notes = []
    if not ours(landed, origin):  # http to https, bare to www, a port: the pages report links on the origin they landed on
        moved = "%s://%s" % (urlsplit(landed).scheme, urlsplit(landed).netloc.lower())
        host, went = (re.sub(r"^www\.", "", urlsplit(u).hostname or "") for u in (base, landed))
        if went != host:
            die("%s redirects to %s, another host (%s): a sign-in page or another site, so nothing was measured; check the URL it should land on" % (base, landed, urlsplit(landed).hostname))
        notes.append("%s redirects to %s, so the crawl runs on %s" % (base, landed, moved))
        base, origin = landed, moved
    pages_given = list(dict.fromkeys(page_url(urljoin(base, p)) for p in paths)) if paths else None
    off = [p for p in pages_given or [] if not ours(p, origin)]
    if off:
        die("--pages takes paths or URLs on %s (got %s)" % (origin, ", ".join(off)))
    try:
        with open(rc.AXE_PATH, encoding="utf-8") as fh:
            axe = fh.read()
    except OSError as exc:
        axe = None
        notes.append("accessibility not checked: axe-core not readable at %s (%s)" % (rc.AXE_PATH, exc.strerror or exc))
    found, why = engines(os.getcwd())
    if why:
        notes.append(why)
    if not out:
        dk = os.environ.get("DESIGN_KIT_DIR") or ".cc-artifacts/design-kit"
        try:
            os.makedirs(dk, exist_ok=True)
            out = os.path.join(rc.m.checks_dir(dk), "site-" + time.strftime("%Y%m%dT%H%M%SZ", time.gmtime()))
        except OSError as exc:
            die("%s; not measured" % exc)
    os.makedirs(out, exist_ok=True)
    raw = os.path.abspath(tempfile.mkdtemp(prefix=".raw-", dir=out))
    deadline = started + RUN_S
    pages, order, broke, cut = {}, [], None, False
    rc.exit_on_signals()
    ch = rc.Chrome(exe, deadline, call_s=30, start=False)
    try:
        ch.start()
        ch.call("Browser.setDownloadBehavior", {"behavior": "deny"})
        queue = list(pages_given or [page_url(base)])
        seen, beyond = set(queue), set()
        while queue:
            if deadline - time.monotonic() < RESERVE_S:
                broke = "the run's %d s limit ran out" % RUN_S
                if found and not order:
                    notes.append("%s not checked: %s after Chromium, which the limit stopped" % (" and ".join(found), "they run" if len(found) > 1 else "it runs"))
                notes.append("%s: %d queued page%s not measured" % (broke, len(queue), "" if len(queue) == 1 else "s"))
                break
            url = queue.pop(0)
            p = pages.setdefault(url, {"url": url, "runs": [], "links": set(), "ids": set(), "status": None, "failures": []})
            order.append(url)
            for w in widths:
                run = measure(ch, url, w, axe, origin, os.path.join(raw, "%d-chromium-%d.png" % (len(order), w)))
                p["runs"].append(run)
                probe = run.get("probe") or {}
                p["links"].update(x for x in probe.get("links", []) if isinstance(x, str) and ours(x, origin))
                p["ids"].update(x for x in probe.get("ids", []) if isinstance(x, str))
                p["status"] = p["status"] or run.get("doc_status") or probe.get("status") or (None if run.get("error") else 200)
                if probe and str(probe.get("type", "")) not in HTML_TYPES:
                    p["not_html"] = probe.get("type")
                    break
            if pages_given:
                continue
            for link in sorted(p["links"]):
                n = page_url(link)
                if n in seen or NOT_PAGE.search(urlsplit(n).path):
                    continue
                if len(seen) >= a.max_pages:
                    beyond.add(n)
                    continue
                seen.add(n)
                queue.append(n)
        if beyond:
            notes.append("%d more same-origin pages found past --max-pages %d were not measured; links to them were checked for an answer only" % (len(beyond), a.max_pages))
        measured = [u for u in order if not pages[u].get("not_html") and any(r.get("probe") for r in pages[u]["runs"])]
        if found and measured:
            runs, cut = other_engines(found, os.getcwd(), measured, widths, rc.AXE_PATH if axe else None, raw, deadline, notes)
            for run in runs:
                p = pages.get(run.get("url"))
                if p is not None:
                    p["runs"].append(run)
                    p["ids"].update(x for x in (run.get("probe") or {}).get("ids", []) if isinstance(x, str))
    except (OSError, EOFError, RuntimeError, TimeoutError) as exc:
        if isinstance(exc, TimeoutError) and time.monotonic() >= deadline:
            broke = "the run's %d s limit ran out" % RUN_S
            if found:
                notes.append("%s not checked: %s after Chromium, which the limit stopped" % (" and ".join(found), "they run" if len(found) > 1 else "it runs"))
        else:
            broke = "the browser failed (%s)" % str(exc)[:200]
        notes.append(broke + "; what was measured before is reported")
    try:
        check_links(pages, origin, notes)
        multi = any(r["engine"] != "chromium" for p in pages.values() for r in p["runs"])
        notes += ["no capture of %s at %s %d px: %s" % (path_of(u), r["engine"], r["width"], r["shot_error"]) for u in order for r in pages[u]["runs"] if r.get("shot_error")]
        for u in order:
            p = pages[u]
            fails = []
            for r in p["runs"]:
                fails += run_failures(r, multi)
            p["failures"] = merged(fails) + p["failures"]
        used = set()
        for u in order if not broke else []:
            p, rows = pages[u], {}
            for r in p["runs"]:
                if r.get("shot") and os.path.isfile(r["shot"]) and r.get("drawn"):
                    at = "%s %d" % (r["engine"], r["width"]) if multi else str(r["width"])
                    rows.setdefault(r["engine"] if multi else "", []).append({"png": r["shot"], "w": r["drawn"][0], "h": r["drawn"][1], "width": r["width"],
                                                                                 "tags": tags(p["failures"], at)})
            if rows:
                sheet = os.path.join(out, slug(u, used) + ".png")
                try:
                    compose(ch, raw, "%s  (%s)" % (path_of(u), u), list(rows.items()), sheet)
                    p["sheet"] = sheet
                except (TimeoutError, RuntimeError) as exc:
                    notes.append("no sheet for %s: %s" % (path_of(u), str(exc)[:200]))
    except (OSError, EOFError) as exc:
        notes.append("sheets stopped: the browser failed (%s)" % str(exc)[:200])
    finally:
        ch.close()
        shutil.rmtree(raw, ignore_errors=True)

    ran = ["chromium"] + [e for e in found if any(r["engine"] == e for p in pages.values() for r in p["runs"])]
    report = {"site": base, "widths": widths, "engines": ran, "notes": notes, "seconds": round(time.monotonic() - started, 1), "pages": []}
    lines, total, failing = [], 0, 0
    for u in order:
        p = pages[u]
        fs = p.get("failures") or []
        total += len(fs)
        failing += bool(fs)
        report["pages"].append({"url": u, "path": path_of(u), "sheet": p.get("sheet"), "not_html": p.get("not_html"), "failures": fs,
                                "runs": [{k: v for k, v in r.items() if k not in ("shot", "drawn")} | ({"probe": {k: v for k, v in r["probe"].items() if k not in ("links", "ids")}} if r.get("probe") else {})
                                         for r in p["runs"]]})
        for f in fs:
            lines.append("FAIL %s %s%s: %s" % (path_of(u), f["check"], " [%s]" % ",".join(f["at"]) if f["at"] else "", f["text"]))
    report["failures"] = total
    head = "site-check %s: %d page%s x %s px (%s), %d failure%s on %d page%s, %.0f s" % (
        base, len(order), "" if len(order) == 1 else "s", ",".join(map(str, widths)), ", ".join(report["engines"]),
        total, "" if total == 1 else "s", failing, "" if failing == 1 else "s", report["seconds"])
    text = [head] + ["note: " + n for n in notes] + lines + ["sheet %s %s" % (path_of(u), pages[u]["sheet"]) for u in order if pages[u].get("sheet")] + ["report " + os.path.join(out, "report.json")]
    with open(os.path.join(out, "report.json"), "w", encoding="utf-8") as fh:
        json.dump(report, fh, indent=1)
    with open(os.path.join(out, "summary.txt"), "w", encoding="utf-8") as fh:
        fh.write("\n".join(text) + "\n")
    print("\n".join(text))
    if total:
        return 1
    return 2 if broke or cut or not any(r.get("probe") for u in order for r in pages[u]["runs"]) else 0


if __name__ == "__main__":
    try:
        code = main()
    except SystemExit as exc:
        code = 2 if exc.code == 4 else exc.code  # render-check.py's signal exit is "not checked"
    sys.exit(code)
