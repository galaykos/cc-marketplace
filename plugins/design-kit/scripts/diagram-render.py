#!/usr/bin/env python3
"""diagram-render.py — a page's Mermaid fences as inline SVG at write time, for artifact-bundle.py: one headless browser a page through render-check.py's DevTools driver (found and sandboxed as dk check finds and runs it, no network, a throwaway profile), a temp page loading the vendored vendor/mermaid/mermaid.min.js (DESIGN_KIT_MERMAID_JS, harness only, names another), securityLevel strict and htmlLabels off, light and dark from the shell's tokens for a .md page and mermaid's default theme for an HTML page's pre.mermaid, at most 20 diagrams and 60 s a page (DESIGN_KIT_RENDER_S lowers it), each SVG's ids prefixed with its render id, an SVG refused (its fence kept as code with a line) for a script, an on…= handler, javascript:, foreignObject, an href that is not #… or data:, a url() with a scheme or //, @import, or an id another diagram holds.
Misses: what Mermaid draws wrong; labels measured in this browser's fonts; markup the refusal list does not name (checked, not sanitized); a bundler killed with SIGKILL, which leaves the browser.
Why, limits, history: rationale/derivations/plugin-design-kit.md § plugins/design-kit/scripts/diagram-render.py
"""
import html
import importlib.util
import json
import os
import pathlib
import re
import shutil
import signal
import tempfile
import time

HERE = os.path.dirname(os.path.abspath(__file__))
_spec = importlib.util.spec_from_file_location("dkrendercheck", os.path.join(HERE, "render-check.py"))
rc = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(rc)

MAX_DIAGRAMS = 20
RENDER_S = 60
MERMAID_JS = os.path.join(os.path.dirname(HERE), "vendor", "mermaid", "mermaid.min.js")
NO_BROWSER = "not rendered (no browser found); draw it as SVG per references/diagrams.md"
LATER = "not rendered (diagrams render at the next dk bundle)"
DIAGRAM_CSS = "figure.diagram .dk-dark{display:none}@media (prefers-color-scheme: dark){figure.diagram .dk-light{display:none}figure.diagram .dk-dark{display:block}}"
RENDER_PAGE = '<!doctype html><meta charset="utf-8"><body><script src="mermaid.min.js"></script></body>'
INIT_JS = "Promise.resolve().then(() => mermaid.initialize(%s)).then(() => null, e => String((e && e.message) || e))"
RENDER_JS = "Promise.resolve().then(() => mermaid.render(%s, %s)).then(r => ({svg: r.svg}), e => ({error: String((e && e.message) || e)}))"
FENCE = re.compile(r'<pre><code class="language-mermaid">(.*?)</code></pre>|<pre\b([^>]*)>(.*?)</pre>', re.S | re.I)
CLASS = re.compile(r"""\bclass\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s>]+))""", re.I)
ID = re.compile(r'(?<![\w-])id="([^"]*)"')
HEX = re.compile(r"#[0-9a-fA-F]{3,8}")
TOKEN_KEYS = (("background", "--surface"), ("primaryColor", "--surface-2"), ("primaryTextColor", "--ink"), ("primaryBorderColor", "--line"),
              ("secondaryColor", "--surface-2"), ("tertiaryColor", "--surface"), ("lineColor", "--ink-2"), ("textColor", "--ink"),
              ("mainBkg", "--surface-2"), ("nodeBorder", "--line"))
WANTS = {"md": ("light", "dark"), "html": ("default",)}
HANDLER = re.compile(r"\son[a-z]+\s*=", re.I)
HREF = re.compile(r"""\bhref\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s>]+))""", re.I)
URL_SCHEME = re.compile(r"""url\(\s*["']?\s*(?:[a-z][a-z0-9+.-]*:|//)""", re.I)


def render_seconds():
    """RENDER_S, or DESIGN_KIT_RENDER_S when it is a positive number below it."""
    try:
        s = float(os.environ.get("DESIGN_KIT_RENDER_S", ""))
    except ValueError:
        return RENDER_S
    return s if 0 < s < RENDER_S else RENDER_S


def find_fences(doc):
    """Each Mermaid fence of doc in page order: {"start", "end", "kind": "md" | "html", "source"}, the source unescaped."""
    found = []
    for m in FENCE.finditer(doc):
        if m.group(1) is not None:
            found.append({"start": m.start(), "end": m.end(), "kind": "md", "source": html.unescape(m.group(1))})
            continue
        cls = CLASS.search(m.group(2))
        if cls and "mermaid" in next(g for g in cls.groups() if g is not None).split():
            found.append({"start": m.start(), "end": m.end(), "kind": "html", "source": html.unescape(m.group(3))})
    return found


def tokens(shell_text):
    """(light, dark): the custom properties of the shell's first :root, and those with its prefers-color-scheme: dark :root over them."""
    css = re.sub(r"/\*.*?\*/", "", shell_text, flags=re.S)
    decls = lambda body: {k: v.strip() for k, v in re.findall(r"(--[\w-]+)\s*:\s*([^;}]+)", body)}
    first = re.search(r":root\s*\{([^}]*)\}", css)
    light = decls(first.group(1)) if first else {}
    media = re.search(r"@media\s*\(\s*prefers-color-scheme\s*:\s*dark\s*\)\s*\{(?:[^{}]*\{[^{}]*\})*?\s*:root\s*\{([^}]*)\}", css)
    return light, {**light, **(decls(media.group(1)) if media else {})}


def theme_variables(t, dark):
    # mermaid's base theme derives its other colours from hex alone, so a token in another form is left to mermaid's own
    v = {key: t[name] for key, name in TOKEN_KEYS if HEX.fullmatch(t.get(name, ""))}
    if t.get("--font"):
        v["fontFamily"] = t["--font"]
    v["darkMode"] = dark
    return v


def config(theme, variables=None):
    c = {"startOnLoad": False, "securityLevel": "strict", "htmlLabels": False, "flowchart": {"htmlLabels": False}, "theme": theme}
    if variables is not None:
        c["themeVariables"] = variables
    return c


def _one_line(text):
    lines = str(text).strip().splitlines()
    return (lines[0] if lines else "")[:200]


def render(sources, variants, seconds, cut=None):
    """One result per (source, the variant names it takes): {"svgs": {name: svg}} or {"why": text}, the nth source rendered as dk-diagram-<n>-<name>; cut, when given, is the why of a source the time ran out on."""
    exe, _ = rc.find_browser()
    if not exe:
        return [{"why": NO_BROWSER} for _ in sources]
    results = [{"svgs": {}} for _ in sources]
    work = tempfile.mkdtemp(prefix="dk-render-")
    ch = None
    try:
        script = os.environ.get("DESIGN_KIT_MERMAID_JS") or MERMAID_JS
        try:
            shutil.copyfile(script, os.path.join(work, "mermaid.min.js"))
        except OSError as exc:
            return [{"why": "not rendered (%s cannot be read: %s)" % (script, exc.strerror or exc)} for _ in sources]
        with open(os.path.join(work, "render.html"), "w", encoding="utf-8") as fh:
            fh.write(RENDER_PAGE)
        deadline = time.monotonic() + seconds
        left = lambda: max(0.1, deadline - time.monotonic())
        why = None
        try:
            ch = rc.Chrome(exe, deadline)
            _, sid = ch.open(1280, 800)
            failed = ch.call("Page.navigate", {"url": pathlib.Path(work, "render.html").as_uri()}, sid, left()).get("errorText")
            if failed:
                raise RuntimeError(failed)
            if not ch.wait_for(sid, "Page.loadEventFired", left()):
                raise TimeoutError("the page did not load")
            for name, conf in variants:
                wanted = [k for k, (_, names) in enumerate(sources) if name in names]
                if not wanted:
                    continue
                error = ch.evaluate(sid, INIT_JS % json.dumps(conf), left())
                for k in wanted:
                    if "why" in results[k]:
                        continue
                    if error is None:
                        got = ch.evaluate(sid, RENDER_JS % (json.dumps("dk-diagram-%d-%s" % (k + 1, name)), json.dumps(sources[k][0])), left())
                        got = got if isinstance(got, dict) else {}
                    else:
                        got = {"error": error}
                    if isinstance(got.get("svg"), str):
                        results[k]["svgs"][name] = got["svg"]
                    else:
                        results[k] = {"why": "mermaid: " + _one_line(got.get("error") or "no SVG")}
        except TimeoutError as exc:
            if ch is not None and time.monotonic() < ch.deadline - 0.05:
                why = "not rendered (the browser failed: %s)" % _one_line(exc)
            else:
                why = cut or "the page's %g s render cap ran out" % seconds
        except (OSError, EOFError, RuntimeError, ValueError) as exc:
            why = "not rendered (the browser failed: %s)" % _one_line(exc.strerror if isinstance(exc, OSError) and exc.strerror else exc)
        if why:
            for k, (_, names) in enumerate(sources):
                if "why" not in results[k] and set(results[k]["svgs"]) != set(names):
                    results[k] = {"why": why}
        return results
    finally:
        try:
            if ch is not None:
                try:
                    ch.close(grace=2)
                finally:
                    try:
                        os.killpg(ch.proc.pid, signal.SIGKILL)
                    except OSError:
                        pass
                    shutil.rmtree(ch.profile, ignore_errors=True)
        finally:
            shutil.rmtree(work, ignore_errors=True)


def rewrite_ids(svg, rid):
    """svg with every id but rid prefixed rid + "-", and its url(#…), href="#…", xlink:href="#…", aria-labelledby, aria-describedby and <style> #… references with it."""
    known = {x for x in ID.findall(svg) if x != rid}
    if not known:
        return svg
    new = lambda x: rid + "-" + x if x in known else x
    svg = ID.sub(lambda m: 'id="%s"' % new(m.group(1)), svg)
    svg = re.sub(r"""url\(\s*(["']?)#([^)"'\s]+)\1\s*\)""", lambda m: "url(%s#%s%s)" % (m.group(1), new(m.group(2)), m.group(1)), svg)
    svg = re.sub(r'((?<![\w-])(?:xlink:)?href=")#([^"]*)"', lambda m: '%s#%s"' % (m.group(1), new(m.group(2))), svg)
    svg = re.sub(r'((?<![\w-])aria-(?:labelledby|describedby)=")([^"]*)"', lambda m: m.group(1) + " ".join(map(new, m.group(2).split())) + '"', svg)
    ref = re.compile("#(%s)(?![\\w-])" % "|".join(re.escape(x) for x in sorted(known, key=len, reverse=True)))
    return re.sub(r"(<style\b[^>]*>)(.*?)(</style>)", lambda m: m.group(1) + ref.sub(lambda r: "#" + new(r.group(1)), m.group(2)) + m.group(3),
                  svg, flags=re.S | re.I)


def refused(svg):
    """The first reason the refusal list gives to keep svg's fence as code, or None."""
    low = svg.lower()
    if "<script" in low:
        return "its SVG holds <script"
    if HANDLER.search(svg):
        return "its SVG holds an on…= handler"
    if "javascript:" in low or "javascript:" in html.unescape(svg).lower():
        return "its SVG holds javascript:"
    if "foreignobject" in low:
        return "its SVG holds foreignObject"
    for m in HREF.finditer(svg):
        value = next(g for g in m.groups() if g is not None)
        if not value.lower().startswith(("#", "data:")):
            return "its SVG holds an href to " + value[:80]
    if URL_SCHEME.search(svg):
        return "its SVG holds url() with a scheme or //"
    if "@import" in low:
        return "its SVG holds @import"
    return None


def _figure(fence, svgs):
    source = '<details><summary>Diagram source</summary><pre><code class="language-mermaid">%s</code></pre></details>' % html.escape(fence["source"])
    if fence["kind"] == "md":
        return '<figure class="diagram"><div class="dk-light">%s</div><div class="dk-dark">%s</div>%s</figure>' % (svgs[0], svgs[1], source)
    return '<figure class="diagram">%s%s</figure>' % (svgs[0], source)


def apply(doc, shell_text, seconds, report, cut=None):
    """doc with each fence that rendered as a figure, the rest kept as they were, and report.diagrams given {"n", "rendered", "line"} per fence; seconds below 1 starts no browser and keeps every fence with LATER; cut is render's."""
    fences = find_fences(doc)
    if not fences:
        return doc
    head = fences[:MAX_DIAGRAMS]
    whys = ["a page renders at most %d diagrams" % MAX_DIAGRAMS] * len(fences)
    if seconds < 1:
        results = [{"why": LATER} for _ in head]
    else:
        light, dark = tokens(shell_text)
        variants = [("light", config("base", theme_variables(light, False))), ("dark", config("base", theme_variables(dark, True))), ("default", config("default"))]
        results = render([(f["source"], WANTS[f["kind"]]) for f in head], variants, seconds, cut)
    drawn, held = {}, set()
    for k, (fence, result) in enumerate(zip(head, results)):
        whys[k] = result.get("why")
        if whys[k]:
            continue
        svgs = [rewrite_ids(result["svgs"][name], "dk-diagram-%d-%s" % (k + 1, name)) for name in WANTS[fence["kind"]]]
        whys[k] = next((w for w in map(refused, svgs) if w), None)
        if whys[k]:
            continue
        mine = []
        for x in (x for s in svgs for x in ID.findall(s)):
            if x in held or x in mine:
                whys[k] = "its SVG repeats the id %s" % x
                break
            mine.append(x)
        if not whys[k]:
            held.update(mine)
            drawn[k] = svgs
    out, at = [], 0
    for k, fence in enumerate(fences):
        out += [doc[at:fence["start"]], _figure(fence, drawn[k]) if k in drawn else doc[fence["start"]:fence["end"]]]
        at = fence["end"]
        why = whys[k]
        report.diagrams.append({"n": k + 1, "rendered": k in drawn,
                                "line": None if k in drawn else why if why.startswith("not rendered (") else "%d not rendered (%s)" % (k + 1, why)})
    out.append(doc[at:])
    doc = "".join(out)
    if any(fences[k]["kind"] == "md" for k in drawn):
        style = "<style data-dk-diagrams>" + DIAGRAM_CSS + "</style>"
        doc, n = re.subn(r"</head>", lambda m: style + "\n</head>", doc, count=1, flags=re.I)
        doc = doc if n else style + doc
    return doc
