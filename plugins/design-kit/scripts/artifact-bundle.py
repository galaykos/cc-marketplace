#!/usr/bin/env python3
"""artifact-bundle.py — make ONE self-contained HTML artifact, versioned.

Usage: artifact-bundle.py <page.html | page.md | entry.tsx|.jsx|.ts|.js|.mjs | dir> [--name slug] [--out-dir .cc-artifacts/design-kit/artifacts] [--shell page-shell.html] [--zip] [--json] [--live [--session ID]]. --live (the edit hook's call) rewrites <slug>.html stamped v<M>+ and marks the slug changed, adding no version. A folder's page is its index.html, else index.tsx, else index.jsx, else its only .html or .md, else (with neither) its only .tsx, .jsx, .ts or .js. A bundle equal to the newest version but for its stamps adds none and says unchanged (--json: "unchanged": true); one from artifacts/.src/<slug>/ keeps that folder beside its version. Inlines every local stylesheet, script, image, media and CSS url() target as text or a data URI; reports http(s) refs as `network:` and relative links as `unresolved-link:` and each import an HTML page's module script holds as `unresolved-import:` (the script inlined as it is, never compiled); refuses non-UTF-8 input; compiles a script entry with the project's own esbuild (DESIGN_KIT_ESBUILD, node_modules/.bin from the entry's folder up to the project root, PATH; never installed), as argv in its own process group killed at 60 s, before the slug's lock, into one inline script after #root; no esbuild, a failure, a timeout or no output exits 2 with esbuild's first 20 lines escaped, writing nothing; a compiled entry may inline files under the project root alone (its own folder when outside a project), read from esbuild's metafile, and an import from a URL exits 2; renders each Mermaid fence (a .md fence, an HTML pre.mermaid) to inline SVG before the slug's lock in one headless browser from the vendored mermaid.js through diagram-render.py, light and dark for a .md page, at most 20 and 60 s a page, keeping a fence it cannot render as code with a diagram: line; a compile runs outside the slug's lock, which is taken only to number and write: when the input's inode, size or mtime, or the slug's newest version, moved meanwhile it compiles once more, and when they moved again exits 2 writing nothing; refuses .mdx; stamps a design-kit-artifact meta; writes <slug>.html (an index.html, index.htm, index.tsx or index.jsx is named after its folder unless --name says otherwise), keeps every version under .versions/<slug>/ through versions.py, numbered under the slug's lock above the ledger and the files on disk (a linked or unreadable ledger is moved to .bad, never read through a link, and rebuilt); warns over 16 MiB, and when the slug's ledger names another source. A .md input goes through a small stdlib converter (ATX and setext headings, nested and task lists, reference links and images, autolinks, aligned pipe tables, footnotes, a front matter whose title: names the page; raw HTML passes through).
Misses: assets a script loads at runtime (scripts never run, so they are not reported); srcset (reported, not rewritten); a local ref outside the input's tree is left as-is with a warning, never inlined; a tool killed with SIGKILL around the bundler, which outlives it; a file the entry imports that changes during the compile, which no comparison covers; a module script's specifier built at run time; what the browser that renders Mermaid draws wrong. A source whose path changed (a moved project) reads as another source: a warning, nothing refused. The input is found under the slug's lock, the lock taken again once when that finding names another slug; a slug that changes again fails, nothing written; a missing input leaves an empty .versions/<slug>.lock; a .src/<slug>/ folder bundled without --name whose page is not index.html, index.tsx or index.jsx takes its page's slug, so it does not wait on a restore of <slug>.
Why, limits, history: rationale/derivations/plugin-design-kit.md § plugins/design-kit/scripts/artifact-bundle.py
"""
import argparse
import base64
import contextlib
import html
import importlib.util
import json
import mimetypes
import os
import re
import shutil
import signal
import subprocess
import sys
import tempfile
import zipfile

MAX_BYTES = int(os.environ.get("DESIGN_KIT_MAX_BYTES", str(16 * 1024 * 1024)))  # env override exists for the harness only
ABS_RE = re.compile(r"^(?:[a-z][a-z0-9+.-]*:|//)", re.I)
DATA_RE = re.compile(r"^data:", re.I)
HERE = os.path.dirname(os.path.abspath(__file__))
ENTRY_EXT = (".tsx", ".jsx", ".ts", ".js", ".mjs")  # a script entry: compiled by the project's own esbuild (spec decision 2, resolution 19)
TOOL_S = 60  # one esbuild run; DESIGN_KIT_ESBUILD_S lowers it, never raises it (harness only)
LOADERS = ["--loader:.%s=dataurl" % e for e in ("png", "jpg", "jpeg", "gif", "webp", "svg", "woff", "woff2")]
NO_ESBUILD = "no esbuild in this project: write the page as HTML, or add esbuild to the project (npm i -D esbuild)"
NO_MDX = "an .mdx page is not bundled: write it as .md, or as a .tsx component"
URL_EXTERNALS = ["--external:http://*", "--external:https://*", "--external://*"]
NAMESPACED = re.compile(r"^[A-Za-z]+:")
MD_FENCE = re.compile(r"^```[^\S\n]*mermaid[^\S\n]*$", re.M)
HTML_FENCE = re.compile(r"<pre\b[^>]*\bclass\s*=[^>]*\bmermaid\b", re.I)
MODULE_IMPORT = re.compile(r"""(?:\bimport\s*(?:[\w$*{}\s,]+?\s*\bfrom\s*)?|\bexport\s*[\w$*{}\s,]+?\s*\bfrom\s*|\bimport\s*\(\s*)(["'])([^"'\n]+)\1""")


def _beside(name):
    """The module in name.py beside this file, by path: python3 -I leaves this folder off sys.path."""
    spec = importlib.util.spec_from_file_location("dk" + name, os.path.join(HERE, name + ".py"))
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


versions = _beside("versions")


class Report:
    def __init__(self):
        self.inlined = []
        self.network = []
        self.unresolved = []
        self.warnings = []
        self.compiled = None
        self.imports = []
        self.diagrams = []

    def as_dict(self):
        return {
            "inlined": self.inlined,
            "network": self.network,
            "unresolved_links": self.unresolved,
            "warnings": self.warnings,
            "compiled": self.compiled,
            "imports": sorted(set(self.imports)),
            "diagrams": self.diagrams,
        }


def fail(msg, code=2):
    print(f"artifact-bundle: {msg}", file=sys.stderr)
    sys.exit(code)


class Refused(Exception):
    """A bundle refused before anything is written: line says why, detail holds the tool's lines to show under it."""

    def __init__(self, line, detail=()):
        super().__init__(line)
        self.line = line
        self.detail = list(detail)


def refuse(no):
    """Prints no.line, then each detail line indented and escaped as serve.py escapes page text, and exits 2."""
    escape = _beside("serve").escape
    print(f"artifact-bundle: {escape(no.line)}", file=sys.stderr)
    if no.detail:
        for line in no.detail:
            print("  " + escape(line), file=sys.stderr)
    sys.exit(2)


def _under(path, root):
    return path == root or path.startswith(root.rstrip(os.sep) + os.sep)


def project_root(path):
    """The real path of the git top level above path's folder, else CLAUDE_PROJECT_DIR when that folder is under it, else the current folder."""
    folder = os.path.dirname(os.path.abspath(path))
    try:
        r = subprocess.run(["git", "-C", folder, "rev-parse", "--show-cdup"], capture_output=True, text=True, timeout=5, stdin=subprocess.DEVNULL)
        if r.returncode == 0:
            return os.path.realpath(os.path.join(folder, r.stdout.strip()))
    except (OSError, subprocess.SubprocessError):
        pass
    project = os.environ.get("CLAUDE_PROJECT_DIR")
    if project and _under(os.path.realpath(folder), os.path.realpath(project)):
        return os.path.realpath(project)
    return os.path.realpath(os.getcwd())


def find_tool(name, start, root):
    """The absolute path of the name binary to run: DESIGN_KIT_<NAME>, else node_modules/.bin/<name> in start and each parent up to root (only when start is under root), else root's, else PATH's; None when none is found. Refused when the variable names no executable file. Never installs or downloads one."""
    var = "DESIGN_KIT_" + name.upper()
    named = os.environ.get(var)
    if named:
        if not (os.path.isfile(named) and os.access(named, os.X_OK)):
            raise Refused(f"{var} names no executable file: {named}")
        return os.path.abspath(named)
    here, folders = os.path.realpath(start), [root]
    if _under(here, root):
        folders = [here]
        while here != root:
            here = os.path.dirname(here)
            folders.append(here)
    for folder in folders:
        tool = os.path.join(folder, "node_modules", ".bin", name)
        if os.path.isfile(tool) and os.access(tool, os.X_OK):
            return tool
    found = shutil.which(name)
    return os.path.abspath(found) if found else None


def tool_seconds():
    """TOOL_S, or DESIGN_KIT_ESBUILD_S when it is a positive number below it."""
    try:
        s = float(os.environ.get("DESIGN_KIT_ESBUILD_S", ""))
    except ValueError:
        return TOOL_S
    return s if 0 < s < TOOL_S else TOOL_S


@contextlib.contextmanager
def tool_dir():
    """A new dk-tool- folder in TMPDIR, removed with what it holds on any exit."""
    work = tempfile.mkdtemp(prefix="dk-tool-")
    try:
        yield work
    finally:
        shutil.rmtree(work, ignore_errors=True)


def run_tool(argv, cwd, seconds, work):
    """(exit code, timed out, output lines) of argv run with no shell in its own process group, stdout and stderr in work/stderr; the group is killed with SIGKILL on any exit, the wait's timeout included. OSError when argv[0] cannot be run."""
    log, timed_out = os.path.join(work, "stderr"), False
    with open(log, "wb") as fh:
        p = subprocess.Popen(argv, cwd=cwd, stdin=subprocess.DEVNULL, stdout=fh, stderr=fh, start_new_session=True, close_fds=True)
        try:
            p.wait(timeout=seconds)
        except subprocess.TimeoutExpired:
            timed_out = True
        finally:
            try:
                os.killpg(p.pid, signal.SIGKILL)
            except (ProcessLookupError, PermissionError):
                pass
            p.wait()
    with open(log, "rb") as fh:
        return p.returncode, timed_out, fh.read().decode("utf-8", "replace").splitlines()


def compile_entry(entry, root, report):
    """(js, css) esbuild bundles from the entry, run from root; css is "" when esbuild wrote none. Refused when no esbuild is found, or it cannot start, fails, runs past tool_seconds() or writes no bundle."""
    esbuild = find_tool("esbuild", os.path.dirname(entry), root)
    if esbuild is None:
        raise Refused(NO_ESBUILD)
    seconds = tool_seconds()
    with tool_dir() as work:
        out = os.path.join(work, "out.js")
        argv = [esbuild, entry, "--bundle", "--format=iife", "--platform=browser", "--target=es2020", "--log-level=error",
                "--outfile=" + out, "--metafile=" + os.path.join(work, "meta.json")] + LOADERS + URL_EXTERNALS
        try:
            rc, timed_out, lines = run_tool(argv, root, seconds, work)
        except OSError as exc:
            raise Refused(f"esbuild could not run ({exc.strerror}): {esbuild}; nothing was written")
        if timed_out:
            raise Refused("esbuild ran past %g s and was stopped; nothing was written" % seconds, lines[:20])
        if rc != 0:
            raise Refused("esbuild failed (exit %d); nothing was written" % rc, lines[:20])
        if not os.path.isfile(out):
            raise Refused("esbuild wrote no output; nothing was written", lines[:20])
        check_metafile(os.path.join(work, "meta.json"), entry, root)
        css = os.path.join(work, "out.css")
        js, css = read_utf8(out), (read_utf8(css) if os.path.isfile(css) else "")
    report.compiled = esbuild
    return js, css


def check_metafile(path, entry, root):
    """Refused when esbuild's metafile is absent or not one, names an input outside the boundary (root when the entry's real path is under it, else the entry's own folder) or in another namespace, or an external import from a URL."""
    try:
        with open(path, encoding="utf-8") as fh:
            meta = json.load(fh)
    except (OSError, ValueError):
        meta = None
    inputs, outputs = (meta.get("inputs"), meta.get("outputs")) if isinstance(meta, dict) else (None, None)
    if not (isinstance(inputs, dict) and inputs and isinstance(outputs, dict)):
        raise Refused("esbuild wrote no metafile; nothing was written")
    real = os.path.realpath(entry)
    boundary = root if _under(real, root) else os.path.dirname(real)
    for key in inputs:
        named = NAMESPACED.match(key)
        read = key if named else os.path.realpath(os.path.join(root, key))
        if named or not _under(read, boundary):
            raise Refused(f"an import reads outside the project: {read}; nothing was written")
    for output in outputs.values():
        for imp in output.get("imports") or []:
            spec = str(imp.get("path", ""))
            if imp.get("external") is True and spec.lower().startswith(("http:", "https:", "//")):
                raise Refused(f"imports from a URL cannot be bundled; add the package to the project or write the page as HTML: {spec}")


def entry_title(entry, slug):
    """The text after `// title:` on the entry's first line, else slug."""
    with open(entry, "rb") as fh:
        m = re.match(r"\s*//\s*title:(.*)", fh.readline().decode("utf-8", "replace"))
    return (m.group(1).strip() if m else "") or slug


def source_mark(path, out_dir, slug):
    """(inode, size, mtime_ns) of path and the slug's newest version, read with no lock; None when path cannot be stat'ed."""
    try:
        st = os.stat(path)
    except OSError:
        return None
    return st.st_ino, st.st_size, st.st_mtime_ns, versions.list_versions(out_dir, slug, limit=0)["newest"]


def build_outside_lock(src, a, slug, report):
    """None for a page read under the lock; for a script entry, or a page holding a Mermaid fence, {"path", "mark", "doc", "inline"}: the page compiled or rendered before the lock, the mark taken before that, and whether inline_html still runs under the lock. Refused as compile_entry is."""
    if not src.lower().endswith(ENTRY_EXT):
        return render_outside_lock(src, a, slug, report)
    entry = os.path.abspath(src)
    mark = source_mark(entry, a.out_dir, slug)
    js, css = compile_entry(entry, project_root(entry), report)
    return {"path": entry, "mark": mark, "doc": entry_page(a.shell, entry_title(entry, slug), js, css), "inline": False}


def render_outside_lock(src, a, slug, report):
    page = os.path.abspath(src)
    mark = source_mark(page, a.out_dir, slug)
    text = read_utf8(page)
    if not (MD_FENCE if page.lower().endswith(".md") else HTML_FENCE).search(text):
        return None
    diagrams = _beside("diagram-render")
    cap = diagrams.render_seconds()
    by_deadline = a.deadline_s is not None and a.deadline_s - 1 < cap
    seconds = a.deadline_s - 1 if by_deadline else cap
    doc = diagrams.apply(page_html(page, text, a.shell, slug), read_utf8(a.shell), seconds, report, diagrams.LATER if by_deadline else None)
    return {"path": page, "mark": mark, "doc": doc, "inline": True}


def page_html(src, text, shell, slug):
    """text as a page: a .md through the converter into the shell, titled by its own title or slug; anything else as it is."""
    if not src.lower().endswith(".md"):
        return text
    title, body = md_to_html(text)
    return render_shell(shell, title or slug, body)


def entry_page(shell, title, js, css):
    """The shell holding an empty #root with js as one inline script after it, and css, when there is any, as one style before </head>; a </script in js or </style in css is written <\\/script or <\\/style."""
    js = re.sub(r"</(script)", r"<\\/\1", js, flags=re.I)
    doc = render_shell(shell, title, '<div id="root"></div>\n<script>\n' + js + '\n</script>')
    if css:
        css = re.sub(r"</(style)", r"<\\/\1", css, flags=re.I)
        doc = doc.replace("</head>", "<style>\n" + css + "\n</style>\n</head>", 1)
    return doc


def dk_dir():
    """$DESIGN_KIT_DIR (dk.sh exports it, anchored at the project root), else .cc-artifacts/design-kit at the git root (the cwd outside git)."""
    import subprocess
    if os.environ.get("DESIGN_KIT_DIR"):
        return os.environ["DESIGN_KIT_DIR"]
    try:
        r = subprocess.run(["git", "rev-parse", "--show-cdup"], capture_output=True, text=True, timeout=5)
        up = r.stdout.strip() if r.returncode == 0 else ""
    except (OSError, subprocess.SubprocessError):
        up = ""
    return os.path.join(up, ".cc-artifacts", "design-kit")


def read_utf8(path):
    raw = open(path, "rb").read()
    try:
        return raw.decode("utf-8")
    except UnicodeDecodeError as exc:
        prefix = raw[: exc.start]
        line = prefix.count(b"\n") + 1
        col = exc.start - (prefix.rfind(b"\n") + 1) + 1
        fail(f"{path} is not valid UTF-8 at byte {exc.start} (line {line}, column {col})")


entry_file = versions.entry_file


def slugify(s):
    s = re.sub(r"[^a-z0-9]+", "-", s.lower()).strip("-")
    return s or "artifact"


def locate(path, name):
    """(page, folder, slug, error) of the input as it is now: a folder's page is its entry file, a path that names nothing gives its own name's slug, and error says why there is no page."""
    page = entry_file(path) if os.path.isdir(path) else path
    error = None
    if page is None:
        page, error = path, f"no entry file in {path}"
    elif not os.path.isfile(page):
        error = f"no such file: {path}"
    page_name = os.path.basename(os.path.abspath(page))
    folder = os.path.basename(os.path.dirname(os.path.abspath(page))) if not name and page_name.lower() in ("index.html", "index.htm", "index.tsx", "index.jsx") else ""
    return page, folder, slugify(name or folder or os.path.splitext(page_name)[0]), error


INPUT_ROOT = None  # set once per run: the input page's directory; nothing above it is ever read


def _resolve(base_dir, ref):
    """A local path resolved against base_dir (the referring file's directory), or
    None when it escapes INPUT_ROOT — a `../` or absolute ref that leaves the input
    page's tree stays external and is reported. A stylesheet in css/ may still reach
    ../fonts/ because that is inside the page's tree."""
    ref = ref.split("#", 1)[0].split("?", 1)[0]
    root = os.path.realpath(INPUT_ROOT or base_dir)
    target = os.path.realpath(os.path.join(base_dir, ref))
    if target != root and not target.startswith(root + os.sep):
        return None
    return target


def _data_uri(path):
    mime = mimetypes.guess_type(path)[0] or "application/octet-stream"
    if path.lower().endswith(".woff2"):
        mime = "font/woff2"
    elif path.lower().endswith(".woff"):
        mime = "font/woff"
    with open(path, "rb") as fh:
        return f"data:{mime};base64,{base64.b64encode(fh.read()).decode()}"


def _classify(ref):
    if not ref or DATA_RE.match(ref) or ref.startswith("#"):
        return "skip"
    if ABS_RE.match(ref):
        return "network"
    return "local"


def inline_css_urls(css, base_dir, report, origin):
    def repl(m):
        quote, ref = m.group(1), m.group(2).strip()
        kind = _classify(ref)
        if kind == "network":
            report.network.append(ref)
            return m.group(0)
        if kind == "skip":
            return m.group(0)
        path = _resolve(base_dir, ref)
        if path is None:
            report.warnings.append(f"{origin}: url({ref}) resolves outside the input tree, left external")
            return m.group(0)
        if not os.path.isfile(path):
            report.warnings.append(f"{origin}: url({ref}) not found")
            return m.group(0)
        report.inlined.append({"kind": "css-url", "ref": ref})
        return f"url({quote}{_data_uri(path)}{quote})"

    return re.sub(r"url\(\s*(['\"]?)([^'\")]+)\1\s*\)", repl, css)


def _attr(tag, name):
    m = re.search(r"\b" + name + r"\s*=\s*(\"([^\"]*)\"|'([^']*)'|([^\s>]+))", tag, re.I)
    if not m:
        return None
    return m.group(2) if m.group(2) is not None else (m.group(3) if m.group(3) is not None else m.group(4))


def inline_html(doc, base_dir, report):
    # <link rel="stylesheet" href="...">
    def link_repl(m):
        tag = m.group(0)
        rel = (_attr(tag, "rel") or "").lower()
        href = _attr(tag, "href")
        if "stylesheet" not in rel or not href:
            return tag
        kind = _classify(href)
        if kind == "network":
            report.network.append(href)
            return tag
        if kind == "skip":
            return tag
        path = _resolve(base_dir, href)
        if path is None:
            report.warnings.append(f"{href}: resolves outside the input tree, left external")
            return tag
        if not os.path.isfile(path):
            report.warnings.append(f"stylesheet {href} not found")
            return tag
        css = inline_css_urls(read_utf8(path), os.path.dirname(path), report, href)
        report.inlined.append({"kind": "css", "ref": href})
        return f"<style data-inlined=\"{html.escape(href)}\">\n{css}\n</style>"

    doc = re.sub(r"<link\b[^>]*>", link_repl, doc, flags=re.I)

    # <script src="..."></script>
    def script_repl(m):
        tag, inner = m.group(1), m.group(2)
        src = _attr(tag, "src")
        if not src:
            return m.group(0)
        kind = _classify(src)
        if kind == "network":
            report.network.append(src)
            return m.group(0)
        if kind == "skip":
            return m.group(0)
        path = _resolve(base_dir, src)
        if path is None:
            report.warnings.append(f"{src}: resolves outside the input tree, left external")
            return tag
        if not os.path.isfile(path):
            report.warnings.append(f"script {src} not found")
            return m.group(0)
        js = read_utf8(path)
        if "</script" in js.lower():
            report.warnings.append(f"script {src} contains '</script' and was left external")
            return m.group(0)
        report.inlined.append({"kind": "js", "ref": src})
        attrs = re.sub(r"\bsrc\s*=\s*(\"[^\"]*\"|'[^']*'|[^\s>]+)", "", tag[7:-1]).strip()
        attrs = (" " + attrs) if attrs else ""
        return f"<script{attrs} data-inlined=\"{html.escape(src)}\">\n{js}\n</script>"

    doc = re.sub(r"(<script\b[^>]*>)(.*?)</script>", script_repl, doc, flags=re.I | re.S)

    # <img|source|video|audio|embed src="...">
    def media_repl(m):
        tag = m.group(0)
        src = _attr(tag, "src")
        if _attr(tag, "srcset"):
            report.warnings.append("srcset attribute is not rewritten (unsupported)")
        if not src:
            return tag
        kind = _classify(src)
        if kind == "network":
            report.network.append(src)
            return tag
        if kind == "skip":
            return tag
        path = _resolve(base_dir, src)
        if path is None:
            report.warnings.append(f"{src}: resolves outside the input tree, left external")
            return tag
        if not os.path.isfile(path):
            report.warnings.append(f"media {src} not found")
            return tag
        report.inlined.append({"kind": "media", "ref": src})
        return re.sub(r"\bsrc\s*=\s*(\"[^\"]*\"|'[^']*'|[^\s>]+)", f'src="{_data_uri(path)}"', tag, count=1)

    doc = re.sub(r"<(?:img|source|video|audio|embed)\b[^>]*>", media_repl, doc, flags=re.I)

    # inline <style> blocks and style="" attributes
    doc = re.sub(
        r"(<style\b[^>]*>)(.*?)(</style>)",
        lambda m: m.group(1) + inline_css_urls(m.group(2), base_dir, report, "<style>") + m.group(3),
        doc, flags=re.I | re.S,
    )
    doc = re.sub(
        r"style\s*=\s*\"([^\"]*)\"",
        lambda m: 'style="' + inline_css_urls(m.group(1), base_dir, report, "style attr") + '"',
        doc, flags=re.I,
    )

    # relative <a href> to another file
    for m in re.finditer(r"<a\b[^>]*>", doc, flags=re.I):
        href = _attr(m.group(0), "href")
        kind = _classify(href)
        if kind == "network":
            report.network.append(href)
        elif kind == "local" and not href.startswith("#"):
            report.unresolved.append(href)
    return doc


def module_imports(doc, report):
    """Adds each specifier MODULE_IMPORT finds in a type="module" script of doc to report.imports, a comment's too; the script is never rewritten."""
    for m in re.finditer(r"(<script\b[^>]*>)(.*?)</script>", doc, flags=re.I | re.S):
        if (_attr(m.group(1), "type") or "").strip().lower() == "module":
            report.imports.extend(spec for _, spec in MODULE_IMPORT.findall(m.group(2)))


_ITEM = r"^(\s*)([-*]|\d+\.)\s+(.*)$"
_AUTOLINK = ("<http://", "<https://", "<mailto:")
_ALIGN = {(True, True): "center", (True, False): "left", (False, True): "right"}


def _raw_html(line):
    s = line.lstrip()
    return s.startswith("<") and not s.startswith(_AUTOLINK)


def _inline_md(text, ctx):
    held = []

    def hold(markup):
        held.append(markup)
        return f"\x00{len(held) - 1}\x00"

    def ref_src(label, text):
        url = ctx["refs"].get(html.unescape(label or text).strip().lower())
        return None if url is None else hold(html.escape(url))

    def ref_image(m):
        src, alt = ref_src(m.group(2), m.group(1)), m.group(1).replace('"', "&quot;")
        return m.group(0) if src is None else f'<img alt="{alt}" src="{src}">'

    def ref_link(m):
        href = ref_src(m.group(2), m.group(1))
        return m.group(0) if href is None else f'<a href="{href}">{m.group(1)}</a>'

    def note(m):
        key = html.unescape(m.group(1)).lower()
        if key not in ctx["notes"]:
            return m.group(0)
        if key in ctx["order"]:
            n = ctx["order"].index(key) + 1
            return f'<sup><a href="#fn-{n}">{n}</a></sup>'
        ctx["order"].append(key)
        n = len(ctx["order"])
        return f'<sup id="fnref-{n}"><a href="#fn-{n}">{n}</a></sup>'

    text = text.replace("\x00", "\ufffd")
    text = re.sub(r"`([^`]+)`", lambda m: hold(f"<code>{html.escape(m.group(1), quote=False)}</code>"), text)
    text = re.sub(r"<((?:https?://|mailto:)[^\s<>]+)>",
                  lambda m: hold(f'<a href="{html.escape(m.group(1))}">{html.escape(m.group(1), quote=False)}</a>'), text)
    text = html.escape(text, quote=False)
    text = re.sub(r"!\[([^\]]*)\]\(([^)\s]+)\)", r'<img alt="\1" src="\2">', text)
    text = re.sub(r"\[([^\]]+)\]\(([^)\s]+)\)", r'<a href="\2">\1</a>', text)
    text = re.sub(r"!\[([^\]]*)\]\[([^\]]*)\]", ref_image, text)
    text = re.sub(r"\[(?!\^)([^\]]+)\]\[([^\]]*)\]", ref_link, text)
    text = re.sub(r"\[\^([^\]\s]+)\]", note, text)
    text = re.sub(r"\*\*([^*]+)\*\*", r"<strong>\1</strong>", text)
    text = re.sub(r"(?<![*\w])\*([^*]+)\*(?!\w)", r"<em>\1</em>", text)
    return re.sub(r"\x00(\d+)\x00", lambda m: held[int(m.group(1))], text)


def _front_matter(lines):
    if not lines or lines[0].strip() != "---":
        return None, lines
    for k in range(1, len(lines)):
        if lines[k].strip() == "---":
            for ln in lines[1:k]:
                m = re.match(r"^title:\s*(.*?)\s*$", ln)
                if m:
                    t = m.group(1)
                    return (t[1:-1] if len(t) > 1 and t[0] == t[-1] and t[0] in "\"'" else t), lines[k + 1:]
            return None, lines[k + 1:]
    return None, lines


def _definitions(lines, ctx):
    kept, fence = [], False
    for ln in lines:
        if ln.startswith("```"):
            fence = not fence
        elif not fence:
            m = re.match(r"^ {0,3}\[\^([^\]]+)\]:\s*(.*)$", ln)
            if m:
                ctx["notes"].setdefault(m.group(1).lower(), m.group(2).strip()); continue
            m = re.match(r"""^ {0,3}\[([^\]^][^\]]*)\]:\s*(\S+)(?:\s+(?:"[^"]*"|'[^']*'|\([^)]*\)))?\s*$""", ln)
            if m:
                ctx["refs"].setdefault(m.group(1).strip().lower(), m.group(2)); continue
        kept.append(ln)
    return kept


def _list_html(items, ctx):
    out, stack = [], []
    for ws, marker, text in items:
        indent, tag = len(ws.replace("\t", "    ")), ("ul" if marker in "-*" else "ol")
        if not stack or indent > stack[-1][0]:
            out.append(f"<{tag}>"); stack.append([indent, tag])
        else:
            while len(stack) > 1 and indent <= stack[-2][0]:
                out.append(f"</li></{stack.pop()[1]}>")
            out.append("</li>")
            if stack[-1][1] != tag:
                out.append(f"</{stack[-1][1]}><{tag}>"); stack[-1][1] = tag
        m = re.match(r"\[([ xX])\] (.*)$", text)
        if m:
            checked = "" if m.group(1) == " " else " checked"
            out.append(f'<li><label><input type="checkbox"{checked} disabled> {_inline_md(m.group(2), ctx)}</label>')
        else:
            out.append(f"<li>{_inline_md(text, ctx)}")
    out.extend(f"</li></{tag}>" for _, tag in reversed(stack))
    return "".join(out)


def _cells(tag, row, style, ctx):
    return "".join(f"<{tag}{style[k] if k < len(style) else ''}>{_inline_md(c, ctx)}</{tag}>" for k, c in enumerate(row))


def md_to_html(md):
    ctx = {"refs": {}, "notes": {}, "order": []}
    fm_title, lines = _front_matter(md.splitlines())
    lines = _definitions(lines, ctx)
    out, i = [], 0
    atx_title = setext_title = None
    while i < len(lines):
        ln = lines[i]
        if ln.startswith("```"):
            lang = ln[3:].strip()
            j = i + 1
            buf = []
            while j < len(lines) and not lines[j].startswith("```"):
                buf.append(lines[j]); j += 1
            cls = f' class="language-{html.escape(lang)}"' if lang else ""
            out.append(f"<pre><code{cls}>{html.escape(chr(10).join(buf))}</code></pre>")
            i = j + 1; continue
        m = re.match(r"^(#{1,6})\s+(.*)$", ln)
        if m:
            lvl = len(m.group(1)); text = m.group(2).strip()
            if lvl == 1 and atx_title is None:
                atx_title = text
            out.append(f"<h{lvl}>{_inline_md(text, ctx)}</h{lvl}>"); i += 1; continue
        if re.match(r"^\s*(-{3,}|\*{3,})\s*$", ln):
            out.append("<hr>"); i += 1; continue
        if ln.startswith("|") and i + 1 < len(lines) and re.match(r"^\|?\s*:?-{2,}", lines[i + 1]):
            head = [c.strip() for c in ln.strip().strip("|").split("|")]
            delim = [c.strip() for c in lines[i + 1].strip().strip("|").split("|")]
            style = [f' style="text-align:{a}"' if a else "" for a in (_ALIGN.get((c[:1] == ":", c[-1:] == ":")) for c in delim)]
            j = i + 2; rows = []
            while j < len(lines) and lines[j].startswith("|"):
                rows.append([c.strip() for c in lines[j].strip().strip("|").split("|")]); j += 1
            tb = "".join("<tr>" + _cells("td", r, style, ctx) + "</tr>" for r in rows)
            out.append(f"<table><thead><tr>{_cells('th', head, style, ctx)}</tr></thead><tbody>{tb}</tbody></table>")
            i = j; continue
        if re.match(_ITEM, ln):
            items = []
            while i < len(lines) and re.match(_ITEM, lines[i]):
                items.append(re.match(_ITEM, lines[i]).groups()); i += 1
            out.append(_list_html(items, ctx)); continue
        if ln.startswith(">"):
            buf = []
            while i < len(lines) and lines[i].startswith(">"):
                buf.append(lines[i][1:].strip()); i += 1
            out.append(f"<blockquote><p>{_inline_md(' '.join(buf), ctx)}</p></blockquote>"); continue
        if ln.strip() == "":
            i += 1; continue
        if _raw_html(ln):
            out.append(ln); i += 1; continue
        buf, level = [ln.strip()], None
        i += 1
        while i < len(lines) and lines[i].strip() and not lines[i].lstrip().startswith(("#", "```", "|", ">")) \
                and not _raw_html(lines[i]) and not re.match(_ITEM, lines[i]):
            m = re.match(r"^\s*(=+|-+)\s*$", lines[i]); i += 1
            if m:
                level = 1 if m.group(1)[0] == "=" else 2
                break
            buf.append(lines[i - 1].strip())
        text = " ".join(buf)
        if level == 1 and setext_title is None:
            setext_title = text
        tag = f"h{level}" if level else "p"
        out.append(f"<{tag}>{_inline_md(text, ctx)}</{tag}>")
    notes = [f'<li id="fn-{n}">{_inline_md(ctx["notes"][key], ctx)} <a href="#fnref-{n}" aria-label="Back to reference {n}">↩</a></li>'
             for n, key in enumerate(ctx["order"], 1)]
    if notes:
        out.append('<section class="footnotes"><ol>' + "".join(notes) + "</ol></section>")
    return fm_title or atx_title or setext_title, "\n".join(out)


def render_shell(shell_path, title, body):
    shell = read_utf8(shell_path)
    shell = shell.replace("<!-- SLOT: title -->", html.escape(title))
    shell = shell.replace("<!-- SLOT: body -->", body)
    return shell


def main(argv=None):
    def stop(signum, _frame):
        raise SystemExit(128 + signum)
    for s in (signal.SIGTERM, signal.SIGHUP):
        try:
            if signal.getsignal(s) == signal.SIG_DFL:
                signal.signal(s, stop)
        except ValueError:
            pass
    ap = argparse.ArgumentParser(description="make one self-contained HTML artifact")
    ap.add_argument("input")
    ap.add_argument("--name")
    ap.add_argument("--out-dir", default=os.path.join(dk_dir(), "artifacts"))
    ap.add_argument("--shell", default=os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "skills", "artifact", "assets", "page-shell.html"))
    ap.add_argument("--zip", action="store_true")
    ap.add_argument("--json", action="store_true")
    ap.add_argument("--live", action="store_true")
    ap.add_argument("--session")
    ap.add_argument("--deadline-s", type=float)
    a = ap.parse_args(argv)
    if a.live and a.zip:
        fail("--live takes no --zip")
    if a.session is not None and not a.live:
        fail("--session needs --live")

    global INPUT_ROOT
    for _build in range(2):
        report, moved = Report(), False
        src, _, slug, error = locate(a.input, a.name)
        if error is None and src.lower().endswith(".mdx"):
            fail(NO_MDX)
        try:
            built = None if error else build_outside_lock(src, a, slug, report)
        except Refused as no:
            refuse(no)
        os.makedirs(a.out_dir, exist_ok=True)
        try:
            for _ in range(2):
                with versions.slug_lock(a.out_dir, slug, versions.BUNDLE_WAIT_S):  # the input is found under the lock (I2), and read there unless it was built before it
                    src, folder, found, error = locate(a.input, a.name)
                    if found != slug:
                        slug = found
                        continue
                    if error:
                        fail(error)
                    base_dir = os.path.dirname(os.path.abspath(src))
                    INPUT_ROOT = base_dir
                    if built or src.lower().endswith(ENTRY_EXT):
                        moved = built is None or os.path.abspath(src) != built["path"] or source_mark(src, a.out_dir, slug) != built["mark"]
                        if moved:
                            break
                        doc = built["doc"]
                    else:
                        doc = page_html(src, read_utf8(src), a.shell, slug)
                    if not built or built["inline"]:
                        doc = inline_html(doc, base_dir, report)
                        module_imports(doc, report)
                    if a.live:
                        live = versions.live_rebuild(a.out_dir, slug, doc, a.session or None, report.warnings)
                    else:
                        cut = versions.add_version(a.out_dir, slug, doc, os.path.realpath(src), base_dir, report.warnings)
                    break
            else:
                fail(f"the slug of {a.input} changed again while it waited for the lock; bundle it again")
        except versions.Busy as exc:
            fail(str(exc))
        if not moved:
            break
    else:
        fail("the source changed while it was bundled; run dk bundle again")
    out = os.path.join(a.out_dir, f"{slug}.html")
    if a.live:
        version, size = live["newest"], os.path.getsize(out)
    else:
        version, size = cut["version"], cut["bytes"]
    shared = os.path.join(a.out_dir, "index.html")
    if not a.live and folder and shared != out and os.path.exists(shared):
        report.warnings.append("artifacts/index.html from an earlier bundle is left in place")
    if size > MAX_BYTES:
        report.warnings.append(f"artifact is {size} bytes, over the 16 MiB ceiling — embedded raster images are the usual cause")
    zip_path = None
    if a.zip:
        zip_path = os.path.join(a.out_dir, f"{slug}.zip")
        with zipfile.ZipFile(zip_path, "w", zipfile.ZIP_DEFLATED) as z:
            z.write(out, f"{slug}.html")

    if a.live:
        result = {"out": out, "slug": slug, "version": version, "live": True, "changed": live["changed"], "unchanged": not live["changed"], "bytes": size, "zip": None, **report.as_dict()}
    else:
        result = {"out": out, "slug": slug, "version": version, "unchanged": cut["unchanged"], "bytes": size, "zip": zip_path, **report.as_dict()}
    if a.json:
        print(json.dumps(result, indent=1))
    else:
        if a.live:
            print(f"artifact: {out} v{version}+ {size} bytes (live, no version)")
        elif cut["unchanged"]:
            print(f"artifact: {out} v{version} unchanged: the same bytes as v{version}, so no version was added")
        else:
            print(f"artifact: {out} v{version} {size} bytes")
        kinds = {}
        for it in report.inlined:
            kinds[it["kind"]] = kinds.get(it["kind"], 0) + 1
        print("inlined: " + (", ".join(f"{k} {v}" for k, v in sorted(kinds.items())) or "nothing"))
        for n in sorted(set(report.network)):
            print(f"network: {n}")
        for u in sorted(set(report.unresolved)):
            print(f"unresolved-link: {u}")
        for spec in sorted(set(report.imports)):
            print(f"unresolved-import: {spec}")
        for line in dict.fromkeys(d["line"] for d in report.diagrams if d["line"]):
            print(f"diagram: {line}")
        for w in report.warnings:
            print(f"WARN: {w}")
        if zip_path:
            print(f"zip: {zip_path}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
