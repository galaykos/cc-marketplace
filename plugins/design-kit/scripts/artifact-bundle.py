#!/usr/bin/env python3
"""artifact-bundle.py — make ONE self-contained HTML artifact, versioned.

Usage: artifact-bundle.py <page.html | page.md | dir> [--name slug] [--out-dir .cc-artifacts/design-kit/artifacts] [--shell page-shell.html] [--zip] [--json] [--live [--session ID]]. --live (the edit hook's call) rewrites <slug>.html stamped v<M>+ and marks the slug changed, adding no version. A folder's page is its index.html, else its only .html or .md. A bundle equal to the newest version but for its stamps adds none and says unchanged (--json: "unchanged": true); one from artifacts/.src/<slug>/ keeps that folder beside its version. Inlines every local stylesheet, script, image, media and CSS url() target as text or a data URI; reports http(s) refs as `network:` and relative links as `unresolved-link:`; refuses non-UTF-8 input; stamps a design-kit-artifact meta; writes <slug>.html (an index.html or index.htm is named after its folder unless --name says otherwise), keeps every version under .versions/<slug>/ through versions.py, numbered under the slug's lock above the ledger and the files on disk (a linked or unreadable ledger is moved to .bad, never read through a link, and rebuilt); warns over 16 MiB, and when the slug's ledger names another source. A .md input goes through a small stdlib converter (no nested lists, reference links, footnotes, setext headings or task lists; raw HTML passes through).
Misses: assets a script loads at runtime (scripts never run, so they are not reported); srcset (reported, not rewritten); a local ref outside the input's tree is left as-is with a warning, never inlined. A source whose path changed (a moved project) reads as another source: a warning, nothing refused. The input is found under the slug's lock, the lock taken again once when that finding names another slug; a slug that changes again fails, nothing written; a missing input leaves an empty .versions/<slug>.lock; a .src/<slug>/ folder bundled without --name whose page is not index.html takes its page's slug, so it does not wait on a restore of <slug>.
Why, limits, history: rationale/derivations/plugin-design-kit.md § plugins/design-kit/scripts/artifact-bundle.py
"""
import argparse
import base64
import html
import importlib.util
import json
import mimetypes
import os
import re
import sys
import zipfile

MAX_BYTES = int(os.environ.get("DESIGN_KIT_MAX_BYTES", str(16 * 1024 * 1024)))  # env override exists for the harness only
ABS_RE = re.compile(r"^(?:[a-z][a-z0-9+.-]*:|//)", re.I)
DATA_RE = re.compile(r"^data:", re.I)
HERE = os.path.dirname(os.path.abspath(__file__))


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

    def as_dict(self):
        return {
            "inlined": self.inlined,
            "network": self.network,
            "unresolved_links": self.unresolved,
            "warnings": self.warnings,
        }


def fail(msg, code=2):
    print(f"artifact-bundle: {msg}", file=sys.stderr)
    sys.exit(code)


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
    folder = os.path.basename(os.path.dirname(os.path.abspath(page))) if not name and page_name.lower() in ("index.html", "index.htm") else ""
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


def _inline_md(text):
    text = html.escape(text, quote=False)
    text = re.sub(r"!\[([^\]]*)\]\(([^)\s]+)\)", r'<img alt="\1" src="\2">', text)
    text = re.sub(r"\[([^\]]+)\]\(([^)\s]+)\)", r'<a href="\2">\1</a>', text)
    text = re.sub(r"`([^`]+)`", r"<code>\1</code>", text)
    text = re.sub(r"\*\*([^*]+)\*\*", r"<strong>\1</strong>", text)
    text = re.sub(r"(?<![*\w])\*([^*]+)\*(?!\w)", r"<em>\1</em>", text)
    return text


def md_to_html(md):
    out, i, lines = [], 0, md.splitlines()
    title = None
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
            if lvl == 1 and title is None:
                title = text
            out.append(f"<h{lvl}>{_inline_md(text)}</h{lvl}>"); i += 1; continue
        if re.match(r"^\s*(-{3,}|\*{3,})\s*$", ln):
            out.append("<hr>"); i += 1; continue
        if ln.startswith("|") and i + 1 < len(lines) and re.match(r"^\|?\s*:?-{2,}", lines[i + 1]):
            head = [c.strip() for c in ln.strip().strip("|").split("|")]
            j = i + 2; rows = []
            while j < len(lines) and lines[j].startswith("|"):
                rows.append([c.strip() for c in lines[j].strip().strip("|").split("|")]); j += 1
            th = "".join(f"<th>{_inline_md(c)}</th>" for c in head)
            tb = "".join("<tr>" + "".join(f"<td>{_inline_md(c)}</td>" for c in r) + "</tr>" for r in rows)
            out.append(f"<table><thead><tr>{th}</tr></thead><tbody>{tb}</tbody></table>")
            i = j; continue
        if re.match(r"^\s*[-*]\s+", ln) or re.match(r"^\s*\d+\.\s+", ln):
            ordered = bool(re.match(r"^\s*\d+\.", ln)); items = []
            while i < len(lines) and (re.match(r"^\s*[-*]\s+", lines[i]) or re.match(r"^\s*\d+\.\s+", lines[i])):
                items.append(re.sub(r"^\s*(?:[-*]|\d+\.)\s+", "", lines[i])); i += 1
            tag = "ol" if ordered else "ul"
            out.append(f"<{tag}>" + "".join(f"<li>{_inline_md(t)}</li>" for t in items) + f"</{tag}>"); continue
        if ln.startswith(">"):
            buf = []
            while i < len(lines) and lines[i].startswith(">"):
                buf.append(lines[i][1:].strip()); i += 1
            out.append(f"<blockquote><p>{_inline_md(' '.join(buf))}</p></blockquote>"); continue
        if ln.strip() == "":
            i += 1; continue
        if ln.lstrip().startswith("<"):
            out.append(ln); i += 1; continue
        buf = []
        while i < len(lines) and lines[i].strip() and not lines[i].lstrip().startswith(("#", "```", "|", ">", "<")) \
                and not re.match(r"^\s*([-*]|\d+\.)\s+", lines[i]):
            buf.append(lines[i].strip()); i += 1
        out.append(f"<p>{_inline_md(' '.join(buf))}</p>")
    return title, "\n".join(out)


def render_shell(shell_path, title, body):
    shell = read_utf8(shell_path)
    shell = shell.replace("<!-- SLOT: title -->", html.escape(title))
    shell = shell.replace("<!-- SLOT: body -->", body)
    return shell


def main(argv=None):
    ap = argparse.ArgumentParser(description="make one self-contained HTML artifact")
    ap.add_argument("input")
    ap.add_argument("--name")
    ap.add_argument("--out-dir", default=os.path.join(dk_dir(), "artifacts"))
    ap.add_argument("--shell", default=os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "skills", "artifact", "assets", "page-shell.html"))
    ap.add_argument("--zip", action="store_true")
    ap.add_argument("--json", action="store_true")
    ap.add_argument("--live", action="store_true")
    ap.add_argument("--session")
    a = ap.parse_args(argv)
    if a.live and a.zip:
        fail("--live takes no --zip")
    if a.session is not None and not a.live:
        fail("--session needs --live")

    slug = slugify(a.name) if a.name else locate(a.input, None)[2]
    global INPUT_ROOT
    report = Report()

    os.makedirs(a.out_dir, exist_ok=True)
    try:
        for _ in range(2):
            with versions.slug_lock(a.out_dir, slug, versions.BUNDLE_WAIT_S):  # the input is found and read under the lock (I2)
                src, folder, found, error = locate(a.input, a.name)
                if found != slug:
                    slug = found
                    continue
                if error:
                    fail(error)
                base_dir = os.path.dirname(os.path.abspath(src))
                INPUT_ROOT = base_dir
                if src.lower().endswith(".md"):
                    title, body = md_to_html(read_utf8(src))
                    doc = render_shell(a.shell, title or slug, body)
                else:
                    doc = read_utf8(src)
                doc = inline_html(doc, base_dir, report)
                if a.live:
                    live = versions.live_rebuild(a.out_dir, slug, doc, a.session or None, report.warnings)
                else:
                    cut = versions.add_version(a.out_dir, slug, doc, os.path.realpath(src), base_dir, report.warnings)
                break
        else:
            fail(f"the slug of {a.input} changed again while it waited for the lock; bundle it again")
    except versions.Busy as exc:
        fail(str(exc))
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
        for w in report.warnings:
            print(f"WARN: {w}")
        if zip_path:
            print(f"zip: {zip_path}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
