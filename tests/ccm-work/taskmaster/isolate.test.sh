#!/usr/bin/env bash
# Drives skills/visual-decisions/assets/isolate.py, loaded by path as serve.py loads it: the Host rule, containment through symlinks, what a page is, content segments (the token's formula, another process's, forged forms), each policy string byte for byte, where the frame client lands, a page's title and icon, the project id, stdlib-only imports.
# Misses: what serve.py and a browser do with these (serve.test.sh, viewer.test.sh, attack.test.sh); Python versions other than the one that runs it, whose HTMLParser differs at the edges.
# Why, limits, history: rationale/derivations/plugin-taskmaster.md § plugins/taskmaster/scripts/__tests__/isolate.test.sh
set -u
here="$(cd "$(dirname "$0")" && pwd)"
ISOLATE="$here/../../../../skills/visual-decisions/assets/isolate.py"
if ! command -v python3 >/dev/null 2>&1; then
  echo "SKIP: python3 not found"
  echo "isolate.py tests: 0 passed, 0 failed"
  exit 0
fi
T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT
python3 -I - "$ISOLATE" "$T" <<'PY'
import ast, base64, hashlib, hmac, importlib.util, os, sys
from pathlib import Path


def load():
    spec = importlib.util.spec_from_file_location("tm_isolate", sys.argv[1])
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


iso, other = load(), load()  # two loads: two server starts, two secrets
tmp = sys.argv[2]
passed = failed = 0


def eq(name, got, want):
    global passed, failed
    if got == want:
        passed += 1
        print("ok: " + name)
    else:
        failed += 1
        print("FAIL %s: got %r, want %r" % (name, got, want))


def b64(raw):
    return base64.urlsafe_b64encode(raw).rstrip(b"=").decode("ascii")


yes = ["localhost", "LOCALHOST:8080", "127.0.0.1", "127.0.0.1:1", "192.168.1.5:54321", "[::1]", "[::1]:8080", "[fe80::1]:9"]
no = ["", None, "evil.example", "localhost.evil.example", "evil.example:80", "mybox.local", "127.0.0.1.nip.io", "127.1", "1.2.3",
      "256.1.1.1", "::1", "[::1", "[127.0.0.1]", "[::1]:123456", "localhost:", "localhost:abc", "user@localhost", "localhost\t"]
eq("the Host rule takes localhost and IP literals with any port, and nothing else",
   [v for v in yes if not iso.host_ok(v)] + [v for v in no if iso.host_ok(v)], [])

root, out = os.path.join(tmp, "root"), os.path.join(tmp, "root-x")
os.makedirs(os.path.join(root, "sub"))
os.makedirs(out)
open(os.path.join(root, "sub", "a.html"), "w").close()
open(os.path.join(out, "b.html"), "w").close()
os.symlink(os.path.join(root, "sub", "a.html"), os.path.join(root, "in.html"))
os.symlink(os.path.join(out, "b.html"), os.path.join(root, "out.html"))
os.symlink(out, os.path.join(root, "outdir"))
eq("containment follows every symlink: inside stays inside; a link out, a sibling sharing the root's prefix and a NUL are out",
   [iso.inside(root, root), iso.inside(root, os.path.join(root, "sub", "a.html")), iso.inside(root, os.path.join(root, "in.html")),
    iso.inside(Path(root), Path(root) / "sub"), iso.inside(root, os.path.join(root, "out.html")),
    iso.inside(root, os.path.join(root, "outdir", "b.html")), iso.inside(root, out),
    iso.inside(root, os.path.join(root, "sub", "..", "..", "root-x", "b.html")), iso.inside(root, root + "/a\0.html")],
   [True, True, True, True, False, False, False, False, False])

pages = ["current.html", "a/b.HTM", "gallery/index.html", "x.Html", "2026-01-01-a.html", "été/ü.html"]
not_pages = [".a.html", "a/.b/c.html", "a//b.html", "/a.html", "a.html/", "a.txt", "a.html.txt", "", "htm", "../a.html", "a/./b.html",
             "a\x01.html", "a/\x00b.html", "a\x7f.htm", "a\x85.html", "a\x9f.html"]
eq("a page is a .html or .htm name with no empty or dot-led part and no control character",
   [p for p in pages if not iso.is_page(p)] + [p for p in not_pages if iso.is_page(p)], [])

formula = []
for page in ("current.html", "gallery/a b#?.html", "été/ü.html"):
    for mode, suffix in (("f", ""), ("s", ".s")):
        token = b64(hmac.new(iso.SECRET, mode.encode() + b"\0" + page.encode("utf-8"), hashlib.sha256).digest())[:22]
        seg = iso.segment(page, mode)
        formula.append((seg == token + "." + b64(page.encode("utf-8")) + suffix, iso.open_segment(seg) == (page, mode)))
eq("a segment is the 22-character HMAC token of mode, NUL and page, the page in base64url, and .s when static; it opens to (page, mode)",
   formula, [(True, True)] * 6)
eq("a segment opens only in the process that signed it",
   [other.open_segment(iso.segment(p, m)) for p in ("current.html", "été/ü.html") for m in "fs"]
   + [len(iso.SECRET), len(other.SECRET), iso.SECRET != other.SECRET], [None] * 4 + [32, 32, True])
eq("a content URL is /_c/, the segment, then the page percent-encoded but its slashes",
   iso.content_url("gallery/a b#?.html", "f"), "/_c/" + iso.segment("gallery/a b#?.html", "f") + "/gallery/a%20b%23%3F.html")
seg = iso.segment("current.html", "f")
tok, name = seg.split(".")
forged = {
    "one token character changed": tok[:-1] + ("A" if tok[-1] != "A" else "B") + "." + name,
    "the static form of a framed token": seg + ".s",
    "the framed form of a static token": iso.segment("current.html", "s")[:-2],
    "a token signed for another page": tok + "." + b64(b"theme.html"),
    "a token alone": tok,
    "no token": "." + name,
    "a 23-character token": tok + "A." + name,
    "a page name that is not UTF-8": tok + "." + b64(b"\xff.html"),
    "empty": "",
    "a slash after it": seg + "/",
}
eq("a forged or reshaped segment opens nothing", sorted(k for k, v in forged.items() if iso.open_segment(v) is not None), [])

H = "127.0.0.1:54321"
FRAMED = ("sandbox allow-scripts allow-forms allow-modals allow-downloads; default-src 'none'; script-src 'unsafe-inline' 'unsafe-eval' data: blob:; "
          "style-src 'unsafe-inline' data: blob:; img-src data: blob:; font-src data: blob:; media-src data: blob:; connect-src data: blob:; "
          "worker-src blob:; frame-src data: blob:; object-src 'none'; base-uri 'none'; form-action 'none'")
eq("the framed policy is the spec's, ending in frame-ancestors of the Host", iso.page_policy(H, False), FRAMED + "; frame-ancestors http://" + H)
eq("the static policy is the framed one without frame-ancestors", iso.page_policy(H, True), FRAMED)
eq("the viewer policy loads only the Host's /_viewer.js and /_viewer.css and frames only its own origin", iso.viewer_policy(H),
   "default-src 'none'; script-src http://127.0.0.1:54321/_viewer.js; style-src http://127.0.0.1:54321/_viewer.css; connect-src 'self'; "
   "img-src data:; frame-src 'self'; base-uri 'none'; form-action 'none'; frame-ancestors 'none'; require-trusted-types-for 'script'; worker-src 'none'")
eq("the landing and gallery policy frames only the Host's content URLs", iso.server_page_policy(H),
   "default-src 'none'; style-src 'unsafe-inline'; img-src data:; frame-src http://127.0.0.1:54321/_c/; base-uri 'none'; form-action 'none'; "
   "frame-ancestors 'none'")
eq("every other docroot file is sandboxed with no script", iso.FILE_POLICY, "sandbox; default-src 'none'; style-src 'unsafe-inline'; img-src data:")
eq("the common headers and the frame's sandbox tokens", (iso.COMMON, iso.SANDBOX),
   ((("X-Content-Type-Options", "nosniff"), ("Referrer-Policy", "no-referrer"), ("X-DNS-Prefetch-Control", "off")),
    "allow-scripts allow-forms allow-modals allow-downloads"))

TAG = b"<script data-taskmaster-frame>CLIENT</script>"
places = [  # (case, page, the bytes the client must follow)
    ("after the first real head", b'<!doctype html><html lang="en"><head><title>t</title>', b'<!doctype html><html lang="en"><head>'),
    ("a head inside a comment is passed over", b'<!doctype html><!-- <head> --><html lang="en"><head><title>t</title>',
     b'<!doctype html><!-- <head> --><html lang="en"><head>'),
    ("a second head tag is not the one", b"<!doctype html><head><head>", b"<!doctype html><head>"),
    ("a head tag in capitals", b"<!doctype html><HEAD>", b"<!doctype html><HEAD>"),
    ("a quoted > inside the head tag", b'<!doctype html><head title="a>b">', b'<!doctype html><head title="a>b">'),
    ("a byte order mark first", b"\xef\xbb\xbf<!doctype html><head>", b"\xef\xbb\xbf<!doctype html><head>"),
    ("a script before any head", b'<!doctype html><script>var h = "<head>"</script><head>', b"<!doctype html>"),
    ("a style before any head", b"<!doctype html><style>/*<head>*/</style><head>", b"<!doctype html>"),
    ("a textarea before any head", b"<!doctype html><textarea><head></textarea>", b"<!doctype html>"),
    ("a title before any head", b"<!doctype html><title><head></title>", b"<!doctype html>"),
    ("a template before any head", b"<!doctype html><template><head></template>", b"<!doctype html>"),
    ("a head inside an attribute", b'<!doctype html><p title="<head>">x</p><head>', b"<!doctype html>"),
    ("no head: after html", b"<html><body><head>", b"<html>"),
    ("no head: after html with attributes", b'<html lang="en"><p>x', b'<html lang="en">'),
    ("no head or html: after the doctype", b'<!DOCTYPE html>\n<meta charset="utf-8"><head>', b"<!DOCTYPE html>"),
    ("text first: byte 0", b"plain text <head>", b""),
    ("an empty page: byte 0", b"", b""),
    ("a comment a browser ends early: byte 0", b"<!--><head>", b""),
    ("a comment ended by --!> before the doctype: after the doctype", b"<!-- gen --!> <!doctype html><html><head>", b"<!-- gen --!> <!doctype html>"),
    ("an empty comment a browser ends early before the doctype: after the doctype", b"<!--> <!doctype html><head>", b"<!--> <!doctype html>"),
    ("a doctype inside a script is no doctype: byte 0", b"<script>'<!doctype html>'</script><head>", b""),
    ("a bogus comment before the doctype: after the doctype", b"<!x><!doctype html><html><head>", b"<!x><!doctype html>"),
    ("a bogus comment of </ and no letter before the doctype: after the doctype", b"</1> <!doctype html><head>", b"</1> <!doctype html>"),
]
eq("the client lands after the first real head, else after html, else after the doctype, else at byte 0",
   [(case, iso.inject(page, b"CLIENT")) for case, page, before in places if iso.inject(page, b"CLIENT") != before + TAG + page[len(before):]], [])
eq("a page holding an older copy of the client gets the new one first",
   iso.inject(b'<!doctype html><html><head><script data-taskmaster-frame>old</script><p>x', b"new"),
   b'<!doctype html><html><head><script data-taskmaster-frame>new</script><script data-taskmaster-frame>old</script><p>x')

titles = [
    (b"<title>  Two\n  words </title>", "Two words"),
    (b"<title>&amp; more</title>", "& more"),
    (b"<!-- <title>no</title> --><title>yes</title>", "yes"),
    (b'<script>"<title>no</title>"</script><title>yes</title>', "yes"),
    (("<title>%s</title>" % ("x" * 300)).encode(), "x" * 200),
    (b"<title></title>", None),
    (b"<title>   </title>", None),
    (b"<p>no title</p>", None),
    ("<title>café</title>".encode("utf-8"), "café"),
]
eq("a page's title is its first title's text, whitespace collapsed, at most 200 characters, else none",
   [(page, iso.title_of(page)) for page, want in titles if iso.title_of(page) != want], [])
big = "data:image/png;base64," + "A" * (8192 - 22)
icons = [
    (b'<link rel="icon" href="data:image/png;base64,AAAA">', "data:image/png;base64,AAAA"),
    (b'<link rel="Shortcut Icon" href="data:,x"/>', "data:,x"),
    (b"<link rel=icon href=DATA:,x>", "DATA:,x"),
    (b'<link rel="apple-touch-icon" href="data:,a"><link rel="icon" href="data:,b">', "data:,b"),
    (b'<link rel="icon" href="/favicon.png"><link rel="icon" href="data:,b">', None),
    (('<link rel="icon" href="%s">' % big).encode(), big),
    (('<link rel="icon" href="%sA">' % big).encode(), None),
    (b'<link rel="icon">', None),
    (b"<p>no icon</p>", None),
]
eq("a page's icon is its first icon link's href when that is a data: URL of at most 8192 characters, else none",
   [(page[:60], iso.icon_of(page)) for page, want in icons if iso.icon_of(page) != want], [])

link = os.path.join(tmp, "link-root")
os.symlink(root, link)
pid = iso.project_id(root)
eq("the project is the first 12 hex digits of the SHA-256 of the docroot's real path, the same through a link",
   (pid, iso.project_id(link), iso.project_id(Path(root)), iso.project_id(out) != pid),
   (hashlib.sha256(os.path.realpath(root).encode("utf-8")).hexdigest()[:12], pid, pid, True))
made = [iso.segment("current.html", "f"), iso.content_url("current.html", "s"), iso.page_policy(H, False), iso.viewer_policy(H)]
eq("no segment, content URL or policy holds the secret",
   [f for f in (iso.SECRET.hex(), b64(iso.SECRET), base64.b64encode(iso.SECRET).decode()) for m in made if f in m], [])
tree = ast.parse(open(sys.argv[1], encoding="utf-8").read())
names = {(n.module if isinstance(n, ast.ImportFrom) else a.name).split(".")[0]
         for n in ast.walk(tree) if isinstance(n, (ast.Import, ast.ImportFrom)) for a in n.names}
eq("isolate.py imports the standard library only",
   sorted(names - {"base64", "hashlib", "hmac", "html", "ipaddress", "os", "re", "secrets", "urllib"}), [])
print("isolate.py tests: %d passed, %d failed" % (passed, failed))
sys.exit(1 if failed else 0)
PY
