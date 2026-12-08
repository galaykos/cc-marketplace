#!/usr/bin/env python3
"""diagram-render.py — a page's Mermaid fences as inline SVG at write time, for artifact-bundle.py: one headless browser a page through render-check.py's DevTools driver (found and sandboxed as dk check finds and runs it, a throwaway profile, a sealed context that refuses this machine's services too and denies downloads), about:blank running the vendored vendor/mermaid/mermaid.min.js (DESIGN_KIT_MERMAID_JS, harness only, names another), securityLevel strict and htmlLabels off, light and dark from the shell's tokens for a .md page and mermaid's default theme for a pre.mermaid, at most 20 diagrams and 60 s a page (DESIGN_KIT_RENDER_S lowers it), the browser killed at once when that time runs out, each SVG's ids prefixed with its render id, an SVG refused (its fence kept as code with a line) for a script, for markup not in the form the browser writes, for an id another diagram holds, and, read in its tags and styles with entities and CSS escapes decoded and never in its text, for an on…= handler, javascript:, foreignObject, an element SVG does not define (img, iframe, embed…), an href that is not #… or data:, any other attribute but xmlns and style whose value, or a ;-separated item of it, starts with a scheme other than data: or //, a url() or a quoted URL with a scheme or //, or @import.
Misses: what Mermaid draws wrong; labels measured in this browser's fonts; markup the refusal list does not name (checked, not sanitized); a bundler killed with SIGKILL, which leaves the browser.
Why, limits, history: rationale/derivations/plugin-design-kit.md § plugins/design-kit/scripts/diagram-render.py
"""
import html
import importlib.util
import json
import os
import re
import shutil
import signal
import subprocess
import tempfile
import time

HERE = os.path.dirname(os.path.abspath(__file__))
_spec = importlib.util.spec_from_file_location("dkrendercheck", os.path.join(HERE, "render-check.py"))
rc = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(rc)

MAX_DIAGRAMS = 20
RENDER_S = 60
STOP_S = 0.5  # what render may run past its seconds to kill the browser: a caller with a deadline keeps it back
CLOSE_S = 2  # the most a graceful close takes; with less of the render's time left the browser is killed at once
MERMAID_JS = os.path.join(os.path.dirname(HERE), "vendor", "mermaid", "mermaid.min.js")
NO_BROWSER = "not rendered (no browser found); draw it as SVG per references/diagrams.md"
LATER = "not rendered (diagrams render at the next dk bundle)"
DIAGRAM_CSS = "figure.diagram .dk-dark{display:none}@media (prefers-color-scheme: dark){figure.diagram .dk-light{display:none}figure.diagram .dk-dark{display:block}}"
INIT_JS = "Promise.resolve().then(() => mermaid.initialize(%s)).then(() => null, e => String((e && e.message) || e))"
RENDER_JS = "Promise.resolve().then(() => mermaid.render(%s, %s)).then(r => ({svg: r.svg}), e => ({error: String((e && e.message) || e)}))"
PRE = r'<pre\b(?P<attrs>[^>]*)>(?P<pre>.*?)</pre>'
FENCE = {"md": re.compile(r'<pre><code class="language-mermaid">(?P<md>.*?)</code></pre>|' + PRE, re.S | re.I), "html": re.compile(PRE, re.S | re.I)}
CLASS = re.compile(r"""\bclass\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s>]+))""", re.I)
ID = re.compile(r'(?<![\w-])id="([^"]*)"')
HEX = re.compile(r"#[0-9a-fA-F]{3,8}")
TOKEN_KEYS = (("background", "--surface"), ("primaryColor", "--surface-2"), ("primaryTextColor", "--ink"), ("primaryBorderColor", "--line"),
              ("secondaryColor", "--surface-2"), ("tertiaryColor", "--surface"), ("lineColor", "--ink-2"), ("textColor", "--ink"),
              ("mainBkg", "--surface-2"), ("nodeBorder", "--line"))
WANTS = {"md": ("light", "dark"), "html": ("default",)}
HANDLER = re.compile(r"""[\s/"']on[a-z]+\s*=""", re.I)
HREF = re.compile(r"""\bhref\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s>]+))""", re.I)
URL_SCHEME = re.compile(r"""url\(\s*["']?\s*(?:[a-z][a-z0-9+.-]*:|//)""", re.I)
QUOTED_URL = re.compile(r"""["']\s*(?:[a-z][a-z0-9+.-]*:|//)""", re.I)
# a tag as Chrome serializes one: every attribute value double-quoted, with its < > " escaped
TAG = re.compile(r'<(/?)([A-Za-z][A-Za-z0-9:_.-]*)(?:[ \t\n\f\r]+[A-Za-z_:][A-Za-z0-9:_.-]*(?:="[^"<>]*")?)*[ \t\n\f\r]*/?>')
STYLE_ATTR = re.compile(r'[ \t\n\f\r]style="([^"]*)"', re.I)
CSS_ESCAPE = re.compile(r"\\(?:([0-9a-fA-F]{1,6})[ \t\n\r\f]?|(\r\n|[\n\r\f])|(.))", re.S)
ATTR = re.compile(r'[ \t\n\f\r]([A-Za-z_:][A-Za-z0-9:_.-]*)="([^"]*)"')
ADDRESS = re.compile(r"[\x00-\x20]*(?!data:)(?:[a-z][a-z0-9+.-]*:|[/\\]{2})", re.I)  # a URL parser skips C0 controls and spaces before a scheme
SVG_ELEMENTS = frozenset((
    "a animate animatemotion animatetransform circle clippath defs desc ellipse feblend fecolormatrix fecomponenttransfer fecomposite "
    "feconvolvematrix fediffuselighting fedisplacementmap fedistantlight fedropshadow feflood fefunca fefuncb fefuncg fefuncr fegaussianblur "
    "feimage femerge femergenode femorphology feoffset fepointlight fespecularlighting fespotlight fetile feturbulence filter g image line "
    "lineargradient marker mask metadata mpath path pattern polygon polyline radialgradient rect set stop style svg switch symbol text "
    "textpath title tspan use view").split())


def render_seconds():
    """RENDER_S, or DESIGN_KIT_RENDER_S when it is a positive number below it."""
    try:
        s = float(os.environ.get("DESIGN_KIT_RENDER_S", ""))
    except ValueError:
        return RENDER_S
    return s if 0 < s < RENDER_S else RENDER_S


def find_fences(doc, page):
    """Each Mermaid fence of doc in page order: {"start", "end", "kind": "md" | "html", "source"}, the source unescaped; page "md" takes the converter's language-mermaid blocks and pre.mermaid, "html" pre.mermaid alone."""
    found = []
    for m in FENCE[page].finditer(doc):
        if m.groupdict().get("md") is not None:
            found.append({"start": m.start(), "end": m.end(), "kind": "md", "source": html.unescape(m.group("md"))})
            continue
        cls = CLASS.search(m.group("attrs"))
        if cls and "mermaid" in next(g for g in cls.groups() if g is not None).split():
            found.append({"start": m.start(), "end": m.end(), "kind": "html", "source": html.unescape(m.group("pre"))})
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
    """One result per (source, the variant names it takes): {"svgs": {name: svg}} or {"why": text}, the nth source rendered as dk-diagram-<n>-<name>; cut, when given, is the why of a source the time ran out on. Returns within seconds and STOP_S."""
    exe, _ = rc.find_browser()
    if not exe:
        return [{"why": NO_BROWSER} for _ in sources]
    script = os.environ.get("DESIGN_KIT_MERMAID_JS") or MERMAID_JS
    try:
        with open(script, encoding="utf-8", errors="replace") as fh:
            code = fh.read()
    except OSError as exc:
        return [{"why": "not rendered (%s cannot be read: %s)" % (script, exc.strerror or exc)} for _ in sources]
    results = [{"svgs": {}} for _ in sources]
    deadline = time.monotonic() + seconds
    left = lambda: max(0.1, deadline - time.monotonic())
    ch, why, ended = None, None, False
    try:
        try:
            ch = rc.Chrome(exe, deadline)
            ch.call("Browser.setDownloadBehavior", {"behavior": "deny"})
            _, sid = ch.open(1280, 800, ch.sealed())
            ch.call("Runtime.evaluate", {"expression": code}, sid, left())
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
                why = cut or "the page's %g s render cap ran out" % render_seconds()
        except (OSError, EOFError, RuntimeError, ValueError) as exc:
            why = "not rendered (the browser failed: %s)" % _one_line(exc.strerror if isinstance(exc, OSError) and exc.strerror else exc)
        if why:
            for k, (_, names) in enumerate(sources):
                if "why" not in results[k] and set(results[k]["svgs"]) != set(names):
                    results[k] = {"why": why}
        ended = True
        return results
    finally:
        if ch is not None:
            _stop(ch, ended and deadline - time.monotonic() >= CLOSE_S)


def _stop(ch, graceful):
    """Closes the render browser when graceful, else kills its group at once; its group is killed and its profile and singleton folder removed either way."""
    try:
        singleton = os.path.dirname(os.readlink(os.path.join(ch.profile, "SingletonSocket")))
    except OSError:
        singleton = None
    try:
        if graceful:
            ch.close(grace=CLOSE_S / 2)
    finally:
        if ch.proc.returncode is None:  # once close() reaped it, its pid and group id are free for another process to take
            try:
                os.killpg(ch.proc.pid, signal.SIGKILL)
            except OSError:
                pass
        if not graceful:
            try:
                ch.proc.wait(timeout=STOP_S)
            except subprocess.TimeoutExpired:
                pass
            for fd in (ch.cmd_w, ch.out_r):
                if fd is None:
                    continue
                try:
                    os.close(fd)
                except OSError:
                    pass
        shutil.rmtree(ch.profile, ignore_errors=True)
        # a killed browser leaves the folder its profile's SingletonSocket links to in TMPDIR; a closed one removes it itself
        if singleton and os.path.dirname(os.path.realpath(singleton)) == os.path.realpath(tempfile.gettempdir()):
            shutil.rmtree(singleton, ignore_errors=True)


def _ids(svg):
    """The id= values of svg's tags, never of its text (Chrome leaves " unescaped there); [] when svg is not markup as the browser writes it."""
    split = _split(svg)
    return ID.findall(split[0]) if split else []


def rewrite_ids(svg, rid):
    """svg with every id but rid prefixed rid + "-", and its url(#…), href="#…", xlink:href="#…", aria-labelledby, aria-describedby and <style> #… references with it, in its tags and <style> contents alone: a label's text is never changed."""
    known = {x for x in _ids(svg) if x != rid}
    if not known:
        return svg
    new = lambda x: rid + "-" + x if x in known else x
    url = lambda s: re.sub(r"""url\(\s*(["']?)#([^)"'\s]+)\1\s*\)""", lambda m: "url(%s#%s%s)" % (m.group(1), new(m.group(2)), m.group(1)), s)
    ref = re.compile("#(%s)(?![\\w-])" % "|".join(re.escape(x) for x in sorted(known, key=len, reverse=True)))

    def tag(t):
        t = url(ID.sub(lambda m: 'id="%s"' % new(m.group(1)), t))
        t = re.sub(r'((?<![\w-])(?:xlink:)?href=")#([^"]*)"', lambda m: '%s#%s"' % (m.group(1), new(m.group(2))), t)
        return re.sub(r'((?<![\w-])aria-(?:labelledby|describedby)=")([^"]*)"', lambda m: m.group(1) + " ".join(map(new, m.group(2).split())) + '"', t)

    out, at, styled = [], 0, False
    while True:
        lt = svg.find("<", at)
        text = svg[at:] if lt < 0 else svg[at:lt]
        out.append(ref.sub(lambda r: "#" + new(r.group(1)), url(text)) if styled else text)
        if lt < 0:
            return "".join(out)
        m = TAG.match(svg, lt)
        out.append(tag(m.group(0)))
        if m.group(2).lower() == "style":
            styled = not m.group(1)
        at = m.end()


def _split(svg):
    """(tags, css) when svg is markup as the browser writes it, each < opening a TAG and each <style> closed: the text of its tags, and of its <style> contents and style= values; else None."""
    tags, css, at, opened = [], [], 0, None
    while True:
        lt = svg.find("<", at)
        if lt < 0:
            return None if opened is not None else ("\n".join(tags), "\n".join(css))
        m = TAG.match(svg, lt)
        if not m:
            return None
        tags.append(m.group(0))
        css += STYLE_ATTR.findall(m.group(0))
        if m.group(2).lower() == "style":
            if not m.group(1):
                opened = m.end() if opened is None else opened
            elif opened is not None:
                css.append(svg[opened:lt])
                opened = None
        at = m.end()


def _decoded(text):
    """text as it stands, then with its CSS escapes decoded, then with its character references and CSS escapes decoded."""
    def char(m):
        if m.group(1):
            n = int(m.group(1), 16)
            return chr(n) if 0 < n <= 0x10FFFF and not 0xD800 <= n <= 0xDFFF else chr(0xFFFD)
        return "" if m.group(2) else m.group(3)
    newlines = lambda s: re.sub(r"\r\n?|\f", "\n", s)  # CSS reads CRLF, CR and FF as one LF before its escapes
    return "\n".join((text, CSS_ESCAPE.sub(char, newlines(text)), CSS_ESCAPE.sub(char, newlines(html.unescape(text)))))


def refused(svg):
    """The first reason the refusal list gives to keep svg's fence as code, or None; text between tags is never read."""
    if "<script" in svg.lower():
        return "its SVG holds <script"
    split = _split(svg)
    tags, css = split if split else (svg, svg)
    seen, css = _decoded(tags), _decoded(css)
    low, css_low = seen.lower(), css.lower()
    if "<script" in low:
        return "its SVG holds <script"
    if HANDLER.search(seen):
        return "its SVG holds an on…= handler"
    if "javascript:" in low or "javascript:" in css_low:
        return "its SVG holds javascript:"
    if "foreignobject" in low or "foreignobject" in css_low:
        return "its SVG holds foreignObject"
    for name in re.findall(r"</?([A-Za-z][\w:.-]*)", tags):
        if name.lower() not in SVG_ELEMENTS:
            return "its SVG holds <%s>, not an SVG element" % name[:40]
    for m in HREF.finditer(tags):
        value = next(g for g in m.groups() if g is not None)
        if not value.lower().startswith(("#", "data:")):
            return "its SVG holds an href to " + value[:80]
    for name, value in ATTR.findall(tags):
        if name.lower() in ("xmlns", "style") or name.lower().startswith("xmlns:"):
            continue
        for item in re.sub(r"[\t\n\r]", "", html.unescape(value)).split(";"):
            if ADDRESS.match(item):
                return "its SVG holds %s= naming %s" % (name, item.strip()[:80])
    if URL_SCHEME.search(seen) or URL_SCHEME.search(css):
        return "its SVG holds url() with a scheme or //"
    if "@import" in low or "@import" in css_low:
        return "its SVG holds @import"
    if QUOTED_URL.search(css):
        return "its SVG holds a quoted URL with a scheme or //"
    if split is None:
        return "its SVG holds markup this check does not read"
    return None


def _figure(fence, svgs):
    source = '<details><summary>Diagram source</summary><pre><code class="language-mermaid">%s</code></pre></details>' % html.escape(fence["source"])
    if fence["kind"] == "md":
        return '<figure class="diagram"><div class="dk-light">%s</div><div class="dk-dark">%s</div>%s</figure>' % (svgs[0], svgs[1], source)
    return '<figure class="diagram">%s%s</figure>' % (svgs[0], source)


def apply(doc, page, shell_text, seconds, report, cut=None):
    """doc with each fence that rendered as a figure, the rest kept as they were, and report.diagrams given {"n", "rendered", "line"} per fence; page is find_fences'; seconds below 1 starts no browser and keeps every fence with LATER; cut is render's."""
    fences = find_fences(doc, page)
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
        for x in (x for s in svgs for x in _ids(s)):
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
