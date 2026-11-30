# isolate.py: the preview's isolation rules, loaded by serve.py by path: the Host rule, containment, what a page is, its signed content URL, each answer's policy, where the frame client goes, a page's title and icon, the project id. Imports the stdlib only.
# Misses: a symlink swapped between inside() and the open; a policy at a bracketed IPv6 Host matches nothing (a CSP source cannot hold one); a UTF-16 page gets the client first and reads as garbage; a <head> after any other tag or text is passed over, so the client goes after <html>, the doctype or at byte 0; a doctype behind 64 KB of comments gets the client first (quirks mode).
# Why, limits, history: rationale/derivations/plugin-taskmaster.md § plugins/taskmaster/skills/visual-decisions/assets/isolate.py
import base64
import hashlib
import hmac
import ipaddress
import os
import re
import secrets
from html.parser import HTMLParser
from urllib.parse import quote, urlsplit

SECRET = secrets.token_bytes(32)
COMMON = (("X-Content-Type-Options", "nosniff"), ("Referrer-Policy", "no-referrer"), ("X-DNS-Prefetch-Control", "off"))
SANDBOX = "allow-scripts allow-forms allow-modals allow-downloads"
CONTENT = "/_c/"
FILE_POLICY = "sandbox; default-src 'none'; style-src 'unsafe-inline'; img-src data:"
# Checked before urlsplit, which drops tabs and newlines and skips userinfo.
HOST_FORM = re.compile(r"(localhost|[0-9.]+|\[[0-9a-f:.]+\])(:[0-9]{1,5})?", re.I | re.A)
SEGMENT = re.compile(r"[A-Za-z0-9_-]{22}\.([A-Za-z0-9_-]+)(\.s)?")
SUFFIX = {"f": "", "s": ".s"}  # framed, static
HEAD_SPAN = 64 * 1024
CONTROL = re.compile(r"[\x00-\x1f\x7f-\x9f]")
SPACE = re.compile(r"[ \t\n\f\r]*")
COMMENT_END = re.compile(r"--!?>")
# What a browser's tokenizer reads as a comment to the first ">": <! not opening a comment or a doctype, <?, and </ before no letter.
BOGUS = re.compile(r"<(?:!(?!--|doctype)|\?|/(?![A-Za-z]))[^>]*>", re.I)
DOCTYPE = re.compile(r"<!doctype[^>]*>", re.I)
# A start tag that every parser ends at the same character.
PLAIN_TAG = re.compile(r"""<[a-z]+([ \t\r\n\f]+[^\s"'<>/=]+([ \t\r\n\f]*=[ \t\r\n\f]*("[^"]*"|'[^']*'|[^\s"'<>=`]+))?)*[ \t\r\n\f]*/?>""", re.I | re.A)
TITLE_MAX = 200
ICON_MAX = 8192


def host_ok(value):
    """True for localhost, an IPv4 or a bracketed IPv6 literal, with an optional port: the Hosts DNS rebinding cannot make a browser send."""
    if not HOST_FORM.fullmatch(value or ""):
        return False
    try:
        host = urlsplit("//" + value).hostname
        return host == "localhost" or ipaddress.ip_address(host).version == (6 if value[0] == "[" else 4)
    except ValueError:
        return False


def inside(root, path):
    """True when path, every symlink followed, is root or lies under it."""
    root, path = os.fspath(root), os.fspath(path)
    if "\0" in root + path:  # Python 3.8's realpath keeps a NUL that a later one refuses
        return False
    root, path = os.path.realpath(root), os.path.realpath(path)
    return path == root or path.startswith(os.path.join(root, ""))


def is_page(rel):
    """True for a docroot-relative name ending .html or .htm, holding no control character, whose every part is non-empty and starts with no dot."""
    return (rel.lower().endswith((".html", ".htm")) and not CONTROL.search(rel)
            and all(part and not part.startswith(".") for part in rel.split("/")))


def _b64url(raw):
    return base64.urlsafe_b64encode(raw).rstrip(b"=").decode("ascii")


def segment(page, mode):
    """The signed first part of page's content URL; mode is "f" (framed) or "s" (static)."""
    name = page.encode("utf-8")
    token = _b64url(hmac.new(SECRET, mode.encode("ascii") + b"\0" + name, hashlib.sha256).digest())[:22]
    return token + "." + _b64url(name) + SUFFIX[mode]


def content_url(page, mode):
    return CONTENT + segment(page, mode) + "/" + quote(page)


def open_segment(seg):
    """(page, mode) when seg is exactly what segment makes for them in this process, else None."""
    form = SEGMENT.fullmatch(seg)
    if not form:
        return None
    mode, name = "s" if form.group(2) else "f", form.group(1)
    try:
        page = base64.urlsafe_b64decode(name + "=" * (-len(name) % 4)).decode("utf-8")
    except ValueError:
        return None
    return (page, mode) if hmac.compare_digest(segment(page, mode), seg) else None


def page_policy(host, static):
    """The policy of a framed content answer, or of a static one, which has no frame-ancestors; host is the request's Host once host_ok took it."""
    policy = ("sandbox " + SANDBOX + "; default-src 'none'; script-src 'unsafe-inline' 'unsafe-eval' data: blob:; "
              "style-src 'unsafe-inline' data: blob:; img-src data: blob:; font-src data: blob:; media-src data: blob:; "
              "connect-src data: blob:; worker-src blob:; frame-src data: blob:; object-src 'none'; base-uri 'none'; form-action 'none'")
    return policy if static else policy + "; frame-ancestors http://" + host


def viewer_policy(host):
    return ("default-src 'none'; script-src http://%s/_viewer.js; style-src http://%s/_viewer.css; connect-src 'self'; img-src data:; "
            "frame-src 'self'; base-uri 'none'; form-action 'none'; frame-ancestors 'none'; require-trusted-types-for 'script'; "
            "worker-src 'none'" % (host, host))


def server_page_policy(host):
    """The landing's and the gallery's policy: inline style, and frames of content URLs only."""
    return ("default-src 'none'; style-src 'unsafe-inline'; img-src data:; frame-src http://%s/_c/; base-uri 'none'; "
            "form-action 'none'; frame-ancestors 'none'" % host)


class _Stop(Exception):
    pass


class _Opening(HTMLParser):
    """at: the end of the last doctype or <html>, or of the first <head>, before anything else a browser could build an element from."""

    def __init__(self, text):
        super().__init__()
        self.at, self.text = 0, text
        self.lines = [0] + [m.end() for m in re.finditer("\n", text)]

    def _offset(self):
        line, column = self.getpos()
        return self.lines[line - 1] + column

    def handle_decl(self, decl):
        self.at = self._offset() + len("<!%s>" % decl)

    def handle_starttag(self, tag, attrs):
        raw = self.get_starttag_text()
        if tag not in ("html", "head") or not PLAIN_TAG.fullmatch(raw):
            raise _Stop
        self.at = self._offset() + len(raw)
        if tag == "head":
            raise _Stop

    def handle_endtag(self, tag):
        raise _Stop

    def handle_data(self, data):
        if data.strip("\xef\xbb\xbf \t\r\n\f"):  # the first three: a UTF-8 byte order mark read as Latin-1
            raise _Stop

    def handle_comment(self, data):
        # A browser also ends one at "<!-->", "<!--->" and "--!>", and never at "-- >"; html.parser differs by version.
        if data.startswith((">", "->")) or "--!>" in data or not self.text.startswith("<!--%s-->" % data, self._offset()):
            raise _Stop

    def unknown_decl(self, data):
        raise _Stop


def _doctype_end(text):
    """Where the doctype a browser keeps ends: one led only by whitespace, comments and bogus comments, each ended where a browser ends it; 0 when there is none."""
    pos = SPACE.match(text, 3 if text.startswith("\xef\xbb\xbf") else 0).end()
    while True:
        if text.startswith("<!--", pos):
            if text.startswith((">", "->"), pos + 4):
                pos = text.index(">", pos + 4) + 1
            else:
                end = COMMENT_END.search(text, pos + 4)
                if not end:
                    return 0
                pos = end.end()
        else:
            bogus = BOGUS.match(text, pos)
            if not bogus:
                break
            pos = bogus.end()
        pos = SPACE.match(text, pos).end()
    doctype = DOCTYPE.match(text, pos)
    return doctype.end() if doctype else 0


def inject(body, client):
    """body with <script data-taskmaster-frame>client</script> after its first <head>, else its <html>, else its doctype, else at byte 0: before any element a browser could run, so never after a <head> inside a comment, script, style, textarea, title, template or attribute, and never before the doctype a browser keeps."""
    opening = _Opening(body[:HEAD_SPAN].decode("latin-1"))
    try:
        opening.feed(opening.text)
    except (_Stop, AssertionError, NotImplementedError):  # the last two: an older Python at a malformed "<!["
        pass
    at = max(opening.at, _doctype_end(opening.text))
    return body[:at] + b"<script data-taskmaster-frame>" + client + b"</script>" + body[at:]


class _Title(HTMLParser):
    def __init__(self):
        super().__init__()
        self.inside, self.parts = False, []

    def handle_starttag(self, tag, attrs):
        if tag == "title":
            self.inside = True

    def handle_endtag(self, tag):
        if tag == "title" and self.inside:
            raise _Stop

    def handle_data(self, data):
        if self.inside:
            self.parts.append(data)


class _Icon(HTMLParser):
    def __init__(self):
        super().__init__()
        self.href = None

    def handle_starttag(self, tag, attrs):
        if tag != "link":
            return
        first = {}
        for name, value in attrs:
            first.setdefault(name, value or "")
        if "icon" in first.get("rel", "").lower().split():
            self.href = first.get("href", "")
            raise _Stop


def _parse(parser, body):
    try:
        parser.feed(body.decode("utf-8", "replace"))
        parser.close()
    except (_Stop, AssertionError, NotImplementedError):
        pass
    return parser


def title_of(body):
    """The text of the page's first <title>, whitespace collapsed, at most TITLE_MAX characters; None when there is none or it is blank."""
    return " ".join("".join(_parse(_Title(), body).parts).split())[:TITLE_MAX] or None


def icon_of(body):
    """The href of the page's first <link> whose rel holds icon, when that is a data: URL of at most ICON_MAX characters, else None."""
    href = (_parse(_Icon(), body).href or "").strip(" \t\n\r\f")
    return href if href[:5].lower() == "data:" and len(href) <= ICON_MAX else None


def project_id(root):
    """What names a docroot to a viewer: the first 12 hex digits of the SHA-256 of its real path (its UTF-8 bytes; os.fsencode never raises on a name that is not)."""
    return hashlib.sha256(os.fsencode(os.path.realpath(os.fspath(root)))).hexdigest()[:12]
