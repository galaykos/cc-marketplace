#!/usr/bin/env bash
# Drives artifact-bundle.py: inlining and numbered versions under the slug's lock, the Markdown converter's forms escaped, folder entries, script entries through a stub esbuild, an HTML page's module scripts reported, and Mermaid fences through the vendored mermaid.js and a stub one in a sealed browser that reaches no service of this machine; every refusal writes nothing.
# NOT PROVEN here: that dk bundle prints the report (dk.test.sh); a real esbuild (check.test.sh, when one is found); how a rendered diagram looks (no pixel is compared).
# Why, limits, history: rationale/derivations/plugin-design-kit.md § plugins/design-kit/scripts/__tests__/artifact-bundle.test.sh
set -euo pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"
tmp="$(mktemp -d)"; trap '[ -z "${lp:-}" ] || kill "$lp" 2>/dev/null; rm -rf "$tmp"' EXIT
b="python3 $here/artifact-bundle.py"
out="$tmp/out"

mkdir -p "$tmp/site/css" "$tmp/site/img" "$tmp/site/fonts"
printf 'body{background:url(../img/dot.png);} @font-face{font-family:F;src:url(../fonts/f.woff2)}' > "$tmp/site/css/a.css"
printf 'console.log("hi")' > "$tmp/site/app.js"
printf '\x89PNG\r\n\x1a\nfake' > "$tmp/site/img/dot.png"
printf 'wOF2fake' > "$tmp/site/fonts/f.woff2"
cat > "$tmp/site/index.html" <<'EOF'
<!doctype html><html><head><title>Fixture</title>
<link rel="stylesheet" href="css/a.css">
<script src="https://cdn.example.com/lib.js"></script>
</head><body>
<img src="img/dot.png" alt="">
<a href="about.html">about</a> <a href="#top">top</a>
<script src="app.js"></script>
</body></html>
EOF

r1="$($b "$tmp/site/index.html" --name fixture --out-dir "$out")"
f="$out/fixture.html"
[ -f "$f" ] || { echo "FAIL: no output"; exit 1; }
grep -q 'data:image/png;base64,' "$f" || { echo "FAIL: png not inlined"; exit 1; }
grep -q 'data:font/woff2;base64,' "$f" || { echo "FAIL: woff2 not inlined"; exit 1; }
grep -q 'console.log("hi")' "$f" || { echo "FAIL: js not inlined"; exit 1; }
grep -q 'background:url(' "$f" || { echo "FAIL: css not inlined"; exit 1; }
grep -qE 'src="app.js"|href="css/a.css"|url\(\.\./img' "$f" && { echo "FAIL: local ref left"; exit 1; }
grep -q 'src="https://cdn.example.com/lib.js"' "$f" || { echo "FAIL: https script should stay external"; exit 1; }
case "$r1" in *"network: https://cdn.example.com/lib.js"*) ;; *) echo "FAIL: network not reported: $r1"; exit 1 ;; esac
case "$r1" in *"unresolved-link: about.html"*) ;; *) echo "FAIL: relative link not reported"; exit 1 ;; esac
grep -qE '<meta name="design-kit-artifact" content="fixture v1 [0-9]{4}-' "$f" || { echo "FAIL: v1 stamp"; exit 1; }
grep -qE '<meta name="design-kit-tokens" content="none (none|[0-9a-f]{7,})">' "$f" || { echo "FAIL: tokens stamp on artifact"; grep design-kit-tokens "$f"; exit 1; }
[ "$(grep -c 'name="design-kit-tokens"' "$f")" -eq 1 ] || { echo "FAIL: tokens stamp duplicated"; exit 1; }
[ -f "$out/.versions/fixture/v1.html" ] || { echo "FAIL: v1 not kept"; exit 1; }

printf '\nconsole.log("two")' >> "$tmp/site/app.js"  # a change: identical bytes would add no version
$b "$tmp/site/index.html" --name fixture --out-dir "$out" --zip >/dev/null
grep -q 'content="fixture v2 ' "$f" || { echo "FAIL: v2 stamp"; exit 1; }
[ -f "$out/.versions/fixture/v2.html" ] && [ -f "$out/.versions/fixture/v1.html" ] || { echo "FAIL: versions not both kept"; exit 1; }
python3 -c "import json,sys;d=json.load(open('$out/fixture.versions.json'));sys.exit(0 if [v['v'] for v in d['versions']]==[1,2] else 1)" || { echo "FAIL: ledger"; exit 1; }
[ -f "$out/fixture.zip" ] || { echo "FAIL: zip"; exit 1; }
python3 -c "import zipfile;assert zipfile.ZipFile('$out/fixture.zip').namelist()==['fixture.html']"

cat > "$tmp/doc.md" <<'EOF'
# Status report

Some *text* with `code` and a [link](https://example.com).

| col a | col b |
|---|---|
| 1 | 2 |

- one
- two

```sh
echo hi
```
EOF
$b "$tmp/doc.md" --out-dir "$out" >/dev/null
d="$out/doc.html"
grep -q '<title>Status report</title>' "$d" || { echo "FAIL: md title"; exit 1; }
grep -q '<h1>Status report</h1>' "$d" || { echo "FAIL: md h1"; exit 1; }
grep -q '<table><thead><tr><th>col a</th><th>col b</th></tr></thead><tbody><tr><td>1</td><td>2</td></tr></tbody></table>' "$d" || { echo "FAIL: md table"; exit 1; }
grep -q '<pre><code class="language-sh">echo hi</code></pre>' "$d" || { echo "FAIL: md code"; exit 1; }
grep -q '<ul><li>one</li><li>two</li></ul>' "$d" || { echo "FAIL: md list"; exit 1; }
grep -q '<em>text</em> with <code>code</code> and a <a href="https://example.com">link</a>' "$d" || { echo "FAIL: md inline"; exit 1; }
grep -q 'data-design-kit-reload' "$d" && { echo "FAIL: reload snippet leaked into an artifact"; exit 1; }

cat > "$tmp/rich.md" <<'EOF'
---
title: Front matter title
---
Setext <One> & co
==========

Intro with a [ref link][docs], a [collapsed][] link, an ![ref image][logo], a [quoted][q] link and <https://example.com/a?b=1&c=2>.

Sub head
--------

- level one & more
  - level two
    1. level three
- [ ] open <task>
- [x] done task

1. first
2. second

| left | centre | right | plain |
|:--|:-:|--:|---|
| a | b <i> | c | d |

Claim with a footnote[^n] and another[^2], the first again[^n].

Alts ![`say "hi"`][logo] and ![a "plain" quote][logo], links [angle](<https://example.com/angle>), [quoted inline](https://example.com/b"onclick=y), ![inline "pic"](img/p"x.png) and [in url](https://example.com/n[^n]).

Badges [![CI](ci.svg)](https://ci.example) and [![x](i.png)][docs], and <https://x.example/[a](b)>.

<https://example.org/line-start>

Text <b>raw</b> & "quotes" <script>x</script>

Para before a rule

---

[docs]: https://example.com/docs "Docs"
[collapsed]: https://example.com/c
[logo]: img/logo.png
[q]: https://example.com/a"onclick=x
[^n]: The note, with <em>markup</em> & text.
[^2]: Second note.
EOF
$b "$tmp/rich.md" --out-dir "$out" >/dev/null
while IFS= read -r want; do
  grep -qF -- "$want" "$out/rich.html" || { echo "FAIL: the converter's new forms: no $want"; exit 1; }
done <<'EOF'
<title>Front matter title</title>
<h1>Setext &lt;One&gt; &amp; co</h1>
<h2>Sub head</h2>
<a href="https://example.com/docs">ref link</a>
<a href="https://example.com/c">collapsed</a>
<img alt="ref image" src="img/logo.png">
<a href="https://example.com/a&quot;onclick=x">quoted</a>
<img alt="say &quot;hi&quot;" src="img/logo.png">
<img alt="a &quot;plain&quot; quote" src="img/logo.png">
<a href="https://example.com/angle">angle</a>
<a href="https://example.com/b&quot;onclick=y">quoted inline</a>
<img alt="inline &quot;pic&quot;" src="img/p&quot;x.png">
<a href="https://example.com/n[^n]">in url</a>
<p>Badges <a href="https://ci.example"><img alt="CI" src="ci.svg"></a> and <a href="https://example.com/docs"><img alt="x" src="i.png"></a>, and <a href="https://x.example/[a](b)">https://x.example/[a](b)</a>.</p>
<a href="https://example.com/a?b=1&amp;c=2">https://example.com/a?b=1&amp;c=2</a>
<ul><li>level one &amp; more<ul><li>level two<ol><li>level three</li></ol></li></ul></li><li><label><input type="checkbox" disabled> open &lt;task&gt;</label></li><li><label><input type="checkbox" checked disabled> done task</label></li></ul>
<ol><li>first</li><li>second</li></ol>
<table><thead><tr><th style="text-align:left">left</th><th style="text-align:center">centre</th><th style="text-align:right">right</th><th>plain</th></tr></thead><tbody><tr><td style="text-align:left">a</td><td style="text-align:center">b &lt;i&gt;</td><td style="text-align:right">c</td><td>d</td></tr></tbody></table>
<p>Claim with a footnote<sup id="fnref-1"><a href="#fn-1">1</a></sup> and another<sup id="fnref-2"><a href="#fn-2">2</a></sup>, the first again<sup><a href="#fn-1">1</a></sup>.</p>
<p><a href="https://example.org/line-start">https://example.org/line-start</a></p>
<p>Text &lt;b&gt;raw&lt;/b&gt; &amp; "quotes" &lt;script&gt;x&lt;/script&gt;</p>
<p>Para before a rule</p>
<section class="footnotes"><ol><li id="fn-1">The note, with &lt;em&gt;markup&lt;/em&gt; &amp; text. <a href="#fnref-1" aria-label="Back to reference 1">↩</a></li><li id="fn-2">Second note. <a href="#fnref-2" aria-label="Back to reference 2">↩</a></li></ol></section>
EOF
for gone in 'title: Front matter title' '[docs]:' '[^n]:'; do
  grep -qF -- "$gone" "$out/rich.html" && { echo "FAIL: the converter's new forms: $gone left on the page"; exit 1; }
done
grep -A1 -F -- '<p>Para before a rule</p>' "$out/rich.html" | grep -qx -- '<hr>' || { echo "FAIL: --- after a blank line is not a rule"; exit 1; }
echo "ok: the Markdown converter renders nested and task lists, reference links and images, setext headings, autolinks, aligned tables and footnotes with back links, each escaped, an image's alt and a link's or image's address (a code span, a quote, a <…> destination or a [^n] in it) stay inside their attribute, an image inside an inline or reference link stays inside it, and an autolink keeps a [a](b) in its address"

printf -- '---\nnot: front matter\n' > "$tmp/nofm.md"
printf -- '---\nIntro paragraph\n\n## Section\n\ntext\n---\nmore\n' > "$tmp/rule.md"
printf 'Setext First\n===\n\n# Atx Title\n' > "$tmp/atx.md"
printf 'Only Setext\n===\n\nbody\n' > "$tmp/setx.md"
printf -- '---\n# a comment\ntitle: Real Title\n---\n\nBody\n' > "$tmp/fmc.md"; printf -- '---\n---\n# Empty front matter\n' > "$tmp/fme.md"
for m in nofm rule atx setx fmc fme; do $b "$tmp/$m.md" --out-dir "$out" >/dev/null; done
for want in 'nofm.html <title>nofm</title>' 'nofm.html <hr>' 'nofm.html <p>not: front matter</p>' 'atx.html <title>Atx Title</title>' \
    'rule.html <p>Intro paragraph</p>' 'rule.html <h2>Section</h2>' 'rule.html <p>more</p>' \
    'atx.html <h1>Setext First</h1>' 'atx.html <h1>Atx Title</h1>' 'setx.html <title>Only Setext</title>' \
    'fmc.html <title>Real Title</title>' 'fmc.html <p>Body</p>' 'fme.html <title>Empty front matter</title>'; do
  grep -qF -- "${want#* }" "$out/${want%% *}" || { echo "FAIL: the converter's edge rules: ${want%% *} has no ${want#* }"; exit 1; }
done
! grep -qF -e 'a comment' -e '<hr>' "$out/fmc.html" && ! grep -qF '<hr>' "$out/fme.html" \
  || { echo "FAIL: front matter holding a # comment line, or empty, should leave no rule and no comment on the page"; exit 1; }
echo "ok: front matter needs its closing --- and key: value lines (a leading rule keeps the lines after it), a # comment line in it and an empty one are front matter, a line-start autolink is a link, --- right under a paragraph is a heading and after a blank line a rule, and the title is front matter's, then an ATX h1, then a setext h1, then the slug"

printf '#tag\n\n| not a table\n' > "$tmp/stray.md"
python3 -I -c 'import subprocess, sys; subprocess.run(sys.argv[1:], stdout=subprocess.DEVNULL, timeout=30, check=True)' \
  python3 "$here/artifact-bundle.py" "$tmp/stray.md" --out-dir "$out" || { echo "FAIL: a stray # or | line hung or failed the bundle"; exit 1; }
grep -qF -- '<p>#tag</p>' "$out/stray.html" && grep -qF -- '<p>| not a table</p>' "$out/stray.html" \
  || { echo "FAIL: a stray # or | line is not a paragraph"; exit 1; }
echo "ok: a line starting # with no space, or | with no table under it, is a paragraph, not a hang"

printf '<html><body>caf\xe9</body></html>' > "$tmp/latin.html"
if err="$($b "$tmp/latin.html" --out-dir "$out" 2>&1)"; then echo "FAIL: latin-1 accepted"; exit 1; fi
case "$err" in *"not valid UTF-8 at byte 15 (line 1, column 16)"*) ;; *) echo "FAIL: utf-8 message: $err"; exit 1 ;; esac

# out-of-tree refs stay external and are reported; nothing outside the input tree is inlined
mkdir -p "$tmp/tree" "$tmp/secret"; echo "SECRET-MARKER-42" > "$tmp/secret/key.txt"
printf '<html><head><link rel="stylesheet" href="../secret/key.txt"></head><body><img src="/etc/hosts"><p>x</p></body></html>' > "$tmp/tree/probe.html"
o="$($b "$tmp/tree/probe.html" --out-dir "$out" 2>&1)"
grep -q "SECRET-MARKER-42" "$out/probe.html" && { echo "FAIL: out-of-tree file inlined"; exit 1; }
case "$o" in *"resolves outside the input tree"*) ;; *) echo "FAIL: out-of-tree ref not reported: $o"; exit 1 ;; esac
grep -q 'href="../secret/key.txt"' "$out/probe.html" || { echo "FAIL: out-of-tree ref not left in place"; exit 1; }

# size ceiling warns (exit 0) — ceiling lowered through the harness-only env override
o="$(DESIGN_KIT_MAX_BYTES=100 $b "$tmp/tree/probe.html" --out-dir "$out" 2>&1)" || { echo "FAIL: over-ceiling should still exit 0"; exit 1; }
case "$o" in *"over the 16 MiB ceiling"*) ;; *) echo "FAIL: no size warning: $o"; exit 1 ;; esac

# an index page takes its folder's name, so two of them keep two histories; the same source again says nothing
idx="$tmp/idx"; real="$(cd "$tmp" && pwd -P)"; mkdir -p "$tmp/a" "$tmp/b" "$tmp/C d" "$tmp/other/a" "$tmp/index"
for p in a/index.html b/index.html "C d/Index.htm" other/a/index.html index/index.html; do printf '<html><head></head><body>from %s</body></html>' "$p" > "$tmp/$p"; done
o="$($b "$tmp/a/index.html" --out-dir "$idx"; $b "$tmp/b" --out-dir "$idx"; $b "$tmp/C d/Index.htm" --out-dir "$idx"; cd "$tmp/a"; $b index.html --out-dir "$idx")"
[ "$(cd "$idx" && echo *.html)" = "a.html b.html c-d.html" ] && grep -q 'from a/index' "$idx/a.html" && grep -q 'from b/index' "$idx/b.html" \
  || { echo "FAIL: two index pages in different folders make two slugs: $(cd "$idx" && echo *.html)"; exit 1; }
case "$o" in *WARN:*) echo "FAIL: one source per slug warned: $o"; exit 1 ;; esac
# another source for a slug warns and joins the history as it stands; the ledger then names it
one="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["versions"])' "$idx/a.versions.json")"
o="$($b "$tmp/other/a/index.html" --out-dir "$idx")"
case "$o" in *"WARN: slug \"a\" already holds versions of $real/a/index.html; pass --name to keep them apart"*) ;; *) echo "FAIL: a second source for a slug warns: $o"; exit 1 ;; esac
python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); assert str(d["versions"][:-1])==sys.argv[2] and len(d["versions"])==2 and d["source"]==sys.argv[3], d' "$idx/a.versions.json" "$one" "$real/other/a/index.html" \
  || { echo "FAIL: a second source rewrote the ledger's versions or is not its source"; exit 1; }
case "$($b "$tmp/other/a/index.html" --out-dir "$idx")" in *WARN:*) echo "FAIL: the ledger's own source warned"; exit 1 ;; esac
# a ledger from before 0.20.0 names no source: it takes this one and says nothing; a link to the same file is the same source, and its byte-equal bundle adds no version
printf '{"slug": "old", "versions": [{"v": 1, "sha256": "x"}]}' > "$idx/old.versions.json"
cp "$tmp/a/index.html" "$tmp/old.html"; ln -s old.html "$tmp/link.html"
o="$($b "$tmp/old.html" --out-dir "$idx"; $b "$tmp/link.html" --name old --out-dir "$idx")"
case "$o" in *WARN:*) echo "FAIL: a ledger with no source adopts silently: $o"; exit 1 ;; esac
python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); assert d.get("source")==sys.argv[2] and d["versions"][0]=={"v":1,"sha256":"x"} and [v["v"] for v in d["versions"]]==[1,2], d' "$idx/old.versions.json" "$real/old.html" \
  || { echo "FAIL: a ledger with no source adopts this one and keeps its versions"; exit 1; }
# the index.html every index page shared until 0.20.0 is left and named, unless --name chose the slug or the page itself writes it
left="WARN: artifacts/index.html from an earlier bundle is left in place"
printf OLD > "$idx/index.html"
case "$($b "$tmp/b/index.html" --out-dir "$idx")" in *"$left"*) ;; *) echo "FAIL: an earlier artifacts/index.html is not named"; exit 1 ;; esac
case "$($b "$tmp/b/index.html" --name b --out-dir "$idx")" in *"$left"*) echo "FAIL: --name b named the earlier index.html"; exit 1 ;; esac
[ "$(cat "$idx/index.html")" = OLD ] || { echo "FAIL: the earlier index.html was touched"; exit 1; }
case "$($b "$tmp/index" --out-dir "$idx")" in *"$left"*) echo "FAIL: a folder named index was told its own page is left in place"; exit 1 ;; esac
# at the filesystem root the folder has no name: the file's own name stays
python3 -I -B - "$here/artifact-bundle.py" "$tmp/root" >/dev/null <<'PY'
import importlib.util, os, sys
spec = importlib.util.spec_from_file_location("ab", sys.argv[1]); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
isfile = os.path.isfile
os.path.isfile = lambda p: p == "/index.html" or isfile(p)
m.read_utf8 = lambda p: "<p>at the root</p>"
m.main(["/index.html", "--out-dir", sys.argv[2]])
PY
[ "$(cd "$tmp/root" && echo *.html)" = index.html ] || { echo "FAIL: /index.html should keep the name index: $(cd "$tmp/root" && echo *.html)"; exit 1; }

# a page title never names a slug: a retitled page stays its file's artifact, an index page its folder's
t="$tmp/title"; mkdir -p "$t/deck"
printf '<html><head><title>First</title></head><body>a</body></html>' > "$t/plain.html"
printf '<html><head><title>Index Title</title></head><body>b</body></html>' > "$t/deck/index.html"
$b "$t/plain.html" --out-dir "$t/out" >/dev/null
printf '<html><head><title>Renamed Page</title></head><body>a2</body></html>' > "$t/plain.html"
$b "$t/plain.html" --out-dir "$t/out" >/dev/null; $b "$t/deck/index.html" --out-dir "$t/out" >/dev/null
[ "$(cd "$t/out" && echo *.html)" = "deck.html plain.html" ] && grep -q 'content="plain v2 ' "$t/out/plain.html" \
  || { echo "FAIL: a page title named or renamed a slug: $(cd "$t/out" && echo *.html)"; exit 1; }
echo "ok: a page title never sets or changes a slug"

# two bundles of one slug at once: each waits for the slug's lock, reads its source once it holds it, and takes its own number
r="$tmp/race"; mkdir -p "$r"; printf '<html><head></head><body>one</body></html>' > "$r/a.html"; cp "$r/a.html" "$r/b.html"
$b "$r/a.html" --name race --out-dir "$r/out" >/dev/null
hold() { # hold <seconds> [lock file]: takes the slug's lock, race's unless named, in another process and keeps it that long
  rm -f "$r/held"
  python3 -I -c 'import fcntl, os, sys, time
fd = os.open(sys.argv[1], os.O_RDWR | os.O_CREAT, 0o600); fcntl.flock(fd, fcntl.LOCK_EX)
open(sys.argv[2], "w").close(); time.sleep(float(sys.argv[3]))' "${2:-$r/out/.versions/race.lock}" "$r/held" "$1" &
  hp=$!
  for _ in $(seq 50); do [ -e "$r/held" ] && return 0; sleep 0.1; done
  echo "FAIL: the test could not take the slug's lock"; exit 1
}
hold 1.5
$b "$r/a.html" --name race --out-dir "$r/out" >/dev/null 2>&1 & ap=$!
$b "$r/b.html" --name race --out-dir "$r/out" >/dev/null 2>&1 & bp=$!
sleep 0.5
[ "$(cd "$r/out/.versions/race" && echo v*.html)" = v1.html ] || { echo "FAIL: a bundle did not wait for the slug's lock: $(cd "$r/out/.versions/race" && echo v*.html)"; exit 1; }
printf '<html><head></head><body>A2</body></html>' > "$r/a.html"; printf '<html><head></head><body>B2</body></html>' > "$r/b.html"
wait "$hp"; wait "$ap" && wait "$bp" || { echo "FAIL: a bundle that waited for the lock failed"; exit 1; }
python3 -I - "$r/out" <<'PY' || { echo "FAIL: two bundles at once should take two numbers, each read after the lock, the artifact the newest"; exit 1; }
import json, os, re, sys
out = sys.argv[1]; d = json.load(open(os.path.join(out, "race.versions.json")))
assert [e["v"] for e in d["versions"]] == [1, 2, 3], d
body = lambda p: open(p, "rb").read()
v2, v3 = (body(os.path.join(out, ".versions", "race", "v%d.html" % n)) for n in (2, 3))
assert sorted(re.search(rb"<body>(.*?)</body>", v).group(1) for v in (v2, v3)) == [b"A2", b"B2"], (v2, v3)
assert body(os.path.join(out, "race.html")) == v3
PY
echo "ok: two bundles at once wait for the slug's lock and take two numbers"

# a lock held past the wait: the bundle names what runs and writes nothing
hold 3; before="$(cat "$r/out/race.versions.json")"
if o="$(DESIGN_KIT_LOCK_WAIT=0.3 $b "$r/a.html" --name race --out-dir "$r/out" 2>&1)"; then echo "FAIL: a bundle that could not take the lock exited 0"; exit 1; fi
kill "$hp" 2>/dev/null || true; wait "$hp" 2>/dev/null || true
case "$o" in *"another bundle or restore of race is running"*) ;; *) echo "FAIL: a busy lock should be named: $o"; exit 1 ;; esac
[ "$(cat "$r/out/race.versions.json")" = "$before" ] && [ ! -e "$r/out/.versions/race/v4.html" ] || { echo "FAIL: a bundle that could not take the lock wrote"; exit 1; }
echo "ok: a bundle that cannot take the slug's lock in time writes nothing"

# a bundle started while a restore holds the slug's lock with .src/<slug>/ moved aside waits for the lock and reads the folder put back
if [ -r /proc/self/fd ]; then
  waits() { # waits <pid> <lock file name>: until that bundle has the lock file open, so waits on it, or has exited
    for _ in $(seq 100); do kill -0 "$1" 2>/dev/null && ! ls -l "/proc/$1/fd" 2>/dev/null | grep -qF "/$2" || return 0; sleep 0.1; done
  }
  q="$tmp/wait/out"; mkdir -p "$q/.src/back" "$q/.versions"; printf '<html><head></head><body>put back</body></html>' > "$q/.src/back/index.html"
  hold 60 "$q/.versions/back.lock"; mv "$q/.src/back" "$tmp/wait/aside"
  $b "$q/.src/back" --out-dir "$q" > "$tmp/wait.out" 2>&1 & wp=$!
  waits "$wp" back.lock
  mv "$tmp/wait/aside" "$q/.src/back"; kill "$hp"; wait "$hp" 2>/dev/null || true
  wait "$wp" || { echo "FAIL: a bundle that looked while the source was moved aside under the lock should wait and exit 0: $(cat "$tmp/wait.out")"; exit 1; }
  python3 -I - "$q" <<'PY' || { echo "FAIL: the bundle that waited should cut v1 from the source put back, with its copy"; exit 1; }
import json, os, sys
out = sys.argv[1]; d = json.load(open(os.path.join(out, "back.versions.json")))
assert [(e["v"], e["source"]) for e in d["versions"]] == [(1, True)], d
assert "put back" in open(os.path.join(out, ".versions", "back", "v1.html")).read()
PY
  echo "ok: a bundle that waits on a restore finds the source the restore put back"
  # the same wait for a page with a Mermaid fence: the page found under the lock is rendered, never bundled with its fence as code and no line
  q="$tmp/waitf/out"; mkdir -p "$q/.src/fenced" "$q/.versions"; printf '# Fenced\n\n%s\nflowchart LR\n  A --> B\n%s\n' '```mermaid' '```' > "$q/.src/fenced/index.md"
  hold 60 "$q/.versions/fenced.lock"; mv "$q/.src/fenced" "$tmp/waitf/aside"
  DESIGN_KIT_BROWSER=/nonexistent $b "$q/.src/fenced" --name fenced --out-dir "$q" --json > "$tmp/waitf.json" 2>&1 & wp=$!
  waits "$wp" fenced.lock
  mv "$tmp/waitf/aside" "$q/.src/fenced"; kill "$hp"; wait "$hp" 2>/dev/null || true
  wait "$wp" && python3 -I -c 'import json, sys
d = json.load(open(sys.argv[1]))["diagrams"]
assert [(x["n"], x["rendered"], x["line"]) for x in d] == [(1, False, "not rendered (no browser found); draw it as SVG per references/diagrams.md")], d' "$tmp/waitf.json" \
    || { echo "FAIL: a fenced page found only under the lock should be rendered, its fence named by a diagram line: $(cat "$tmp/waitf.json")"; exit 1; }
  echo "ok: a fenced page found only under the lock is rendered once more, not bundled with its fence silently as code"
  # the folder's page changed while the bundle waited on its slug's lock: it lets that lock go and waits on the new slug's
  p="$tmp/retake/out"; mkdir -p "$p/.src/deck" "$p/.versions"; printf '<p>page</p>' > "$p/.src/deck/page.html"
  hold 60 "$p/.versions/page.lock"; ha=$hp
  $b "$p/.src/deck" --out-dir "$p" > "$tmp/retake.out" 2>&1 & wp=$!
  waits "$wp" page.lock
  printf '<p>index</p>' > "$p/.src/deck/index.html"; hold 60 "$p/.versions/deck.lock"; hb=$hp
  kill "$ha"; wait "$ha" 2>/dev/null || true
  waits "$wp" deck.lock
  kill -0 "$wp" 2>/dev/null && [ ! -e "$p/deck.html" ] || { echo "FAIL: a bundle whose slug changed under the lock should wait on the new slug's lock: $(cat "$tmp/retake.out")"; exit 1; }
  printf '<p>read under the lock</p>' > "$p/.src/deck/index.html"; kill "$hb"; wait "$hb" 2>/dev/null || true
  wait "$wp" && grep -q '<p>read under the lock</p>' "$p/deck.html" && [ ! -e "$p/page.html" ] || { echo "FAIL: a bundle whose slug changed under the lock should read the page once it holds the new slug's lock: $(cat "$tmp/retake.out")"; exit 1; }
  echo "ok: a bundle whose slug changes under the lock takes the new slug's lock before it reads"
else echo "SKIP: no /proc — a bundle waiting on the lock cannot be seen, so the wait under a restore is not exercised"; fi

# a fenced page that cannot be read before the lock (gone a moment) is read under it and rendered, not a traceback
v="$tmp/vanish"; mkdir -p "$v"; printf '# V\n\n%s\nflowchart LR\n  A --> B\n%s\n' '```mermaid' '```' > "$v/page.md"
DESIGN_KIT_BROWSER=/nonexistent python3 -I -B - "$here/artifact-bundle.py" "$v/page.md" "$v/out" <<'PY' || { echo "FAIL: a fenced page unreadable before the lock should be read under it and rendered"; exit 1; }
import contextlib, importlib.util, io, json, sys
spec = importlib.util.spec_from_file_location("ab", sys.argv[1]); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
real, missed = m.read_utf8, []
def flaky(path):
    if path.endswith("page.md") and not missed:
        missed.append(path)
        raise FileNotFoundError(2, "gone a moment", path)
    return real(path)
m.read_utf8 = flaky
said = io.StringIO()
with contextlib.redirect_stdout(said):
    m.main([sys.argv[2], "--out-dir", sys.argv[3], "--json"])
d = json.loads(said.getvalue())["diagrams"]
assert missed and [(x["n"], x["rendered"]) for x in d] == [(1, False)] and d[0]["line"].startswith("not rendered (no browser found)"), d
PY
echo "ok: a fenced page unreadable before the lock is read under it and rendered"

# numbering goes on above the ledger's highest and the highest vN.html on disk, and never rewrites a version file
n="$tmp/num"; mkdir -p "$n/out/.versions/gap"; printf '<p>seven</p>' > "$n/out/.versions/gap/v7.html"
printf '{"slug": "gap", "versions": [{"v": 1}, {"v": 2}]}' > "$n/out/gap.versions.json"
printf '<html><head></head><body>g1</body></html>' > "$n/gap.html"
num() { python3 -I -c 'import json, sys; print(json.load(sys.stdin)["version"])'; }
[ "$($b "$n/gap.html" --out-dir "$n/out" --json | num)" = 8 ] && [ "$(cat "$n/out/.versions/gap/v7.html")" = '<p>seven</p>' ] \
  || { echo "FAIL: the next number should be one above the highest vN.html on disk"; exit 1; }
python3 -I -c 'import json, sys; p = sys.argv[1]; d = json.load(open(p)); d["versions"].append({"v": 12}); json.dump(d, open(p, "w"))' "$n/out/gap.versions.json"
printf '<html><head></head><body>g2</body></html>' > "$n/gap.html"
[ "$($b "$n/gap.html" --out-dir "$n/out" --json | num)" = 13 ] || { echo "FAIL: the next number should be one above the ledger's highest"; exit 1; }
echo "ok: the next number is above the ledger and the files on disk"

# an unreadable ledger is moved to .bad, then .bad.1, rebuilt from the version files on disk, and named; no version file is rewritten
u="$tmp/unread"; mkdir -p "$u"
for i in 1 2; do printf '<html><head></head><body>u%s</body></html>' "$i" > "$u/u.html"; $b "$u/u.html" --out-dir "$u/out" >/dev/null; done
sums() { python3 -I -c 'import hashlib, sys; print([hashlib.sha256(open(p, "rb").read()).hexdigest() for p in sys.argv[1:]])' "$u/out/.versions/u/v1.html" "$u/out/.versions/u/v2.html"; }
kept="$(sums)"; printf 'not json' > "$u/out/u.versions.json"
printf '<html><head></head><body>u3</body></html>' > "$u/u.html"; o="$($b "$u/u.html" --out-dir "$u/out")"
case "$o" in *"WARN: $u/out/u.versions.json was unreadable: moved to $u/out/u.versions.json.bad and rebuilt from the 2 version files on disk"*) ;; *) echo "FAIL: an unreadable ledger should be named with its .bad file: $o"; exit 1 ;; esac
printf '[1' > "$u/out/u.versions.json"
printf '<html><head></head><body>u4</body></html>' > "$u/u.html"; $b "$u/u.html" --out-dir "$u/out" >/dev/null
[ "$(cat "$u/out/u.versions.json.bad")" = 'not json' ] && [ "$(cat "$u/out/u.versions.json.bad.1")" = '[1' ] && [ "$(sums)" = "$kept" ] \
  || { echo "FAIL: a second unreadable ledger should go to .bad.1, the first stay in .bad, and v1 and v2 stay as they were"; exit 1; }
python3 -I - "$u/out" <<'PY' || { echo "FAIL: the ledger rebuilt from disk should hold v1 to v3 as the files are, then v4"; exit 1; }
import hashlib, json, os, re, sys
out = sys.argv[1]; d = json.load(open(os.path.join(out, "u.versions.json")))
assert [e["v"] for e in d["versions"]] == [1, 2, 3, 4], d
for e in d["versions"]:
    data = open(os.path.join(out, ".versions", "u", "v%d.html" % e["v"]), "rb").read()
    assert (e["bytes"], e["sha256"], e["source"]) == (len(data), hashlib.sha256(data).hexdigest(), False), e
    assert re.fullmatch(r"\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d\+00:00", e["date"]), e
PY
echo "ok: an unreadable ledger moves to .bad and is rebuilt from the version files on disk"
# a ledger that is a link is never read through: it is moved aside as an unreadable one is, and named; its target stays as it was
outside='{"slug": "u", "versions": [], "client_secret": "dk-ledger-secret"}'; printf '%s' "$outside" > "$tmp/ledger.out"; kept="$(sums)"
rm "$u/out/u.versions.json"; ln -s "$tmp/ledger.out" "$u/out/u.versions.json"
printf '<html><head></head><body>u5</body></html>' > "$u/u.html"; o="$($b "$u/u.html" --out-dir "$u/out")"
case "$o" in *"WARN: $u/out/u.versions.json was a symbolic link: moved to $u/out/u.versions.json.bad.2 and rebuilt from the 4 version files on disk"*) ;; *) echo "FAIL: a linked ledger should be moved aside and named: $o"; exit 1 ;; esac
[ -L "$u/out/u.versions.json.bad.2" ] && [ -f "$u/out/u.versions.json" ] && [ ! -L "$u/out/u.versions.json" ] && ! grep -qF dk-ledger-secret "$u/out/u.versions.json" \
  && [ "$(cat "$tmp/ledger.out")" = "$outside" ] && [ "$(sums)" = "$kept" ] \
  && python3 -I -c 'import json, sys; assert [e["v"] for e in json.load(open(sys.argv[1]))["versions"]] == [1, 2, 3, 4, 5]' "$u/out/u.versions.json" \
  || { echo "FAIL: a linked ledger should be moved aside, its target neither read into the new ledger nor written"; exit 1; }
echo "ok: a linked ledger is moved aside and never read through"

# identical bytes add no version: a bundle equal to the newest once both lose their design-kit-artifact and design-kit-tokens metas
s="$tmp/same"; mkdir -p "$s/git"; printf '<html><head><title>S</title></head><body>same</body></html>' > "$s/same.html"
(cd "$s" && $b "$s/same.html" --out-dir "$s/out" >/dev/null)
(cd "$s/git" && git init -q && git -c user.name=t -c user.email=t@x commit -q --allow-empty -m init)
art="$(cat "$s/out/same.html")"; led="$(cat "$s/out/same.versions.json")"; sleep 1.1
set +e; o="$(cd "$s/git" && $b "$s/same.html" --out-dir "$s/out" --json)"; rc=$?; set -e
[ "$rc" = 0 ] && python3 -I -c 'import json, sys; d = json.loads(sys.argv[1]); assert d["unchanged"] is True and d["version"] == 1, d' "$o" \
  || { echo "FAIL: a bundle equal to v1 but for its date and tokens stamp should exit 0 with unchanged true and version 1 (rc=$rc): $o"; exit 1; }
[ "$(cat "$s/out/same.html")" = "$art" ] && [ "$(cat "$s/out/same.versions.json")" = "$led" ] && [ ! -e "$s/out/.versions/same/v2.html" ] \
  || { echo "FAIL: an unchanged bundle wrote the artifact, the ledger or a v2"; exit 1; }
case "$($b "$s/same.html" --out-dir "$s/out")" in *"v1 unchanged"*) ;; *) echo "FAIL: an unchanged bundle should say so"; exit 1 ;; esac
printf '<html><head><title>S</title></head><body>changed</body></html>' > "$s/same.html"
[ "$($b "$s/same.html" --out-dir "$s/out" --json | python3 -I -c 'import json, sys; d = json.load(sys.stdin); print(d["version"], d["unchanged"])')" = "2 False" ] \
  || { echo "FAIL: a changed page after an unchanged bundle should be v2"; exit 1; }
echo "ok: a bundle equal to the newest version but for its stamps adds no version"

# a version cut from artifacts/.src/<slug>/ keeps that folder as vN.src/, renamed in from a temp name, links as links; over the cap none, said; any other input none
c="$tmp/copy/out"; h="$c/.src/hero"; mkdir -p "$h/img" "$tmp/copy/away"
printf '<html><head></head><body><img src="img/a.png">hero</body></html>' > "$h/index.html"; printf 'PNGDATA' > "$h/img/a.png"; ln -s ../../../away "$h/out-link"
$b "$h" --out-dir "$c" >/dev/null
v1s="$c/.versions/hero/v1.src"
[ "$(cat "$v1s/index.html")" = "$(cat "$h/index.html")" ] && [ "$(cat "$v1s/img/a.png")" = PNGDATA ] && [ -L "$v1s/out-link" ] && [ "$(readlink "$v1s/out-link")" = ../../../away ] \
  && [ -z "$(find "$c/.versions/hero" -maxdepth 1 -name '.tmp-*')" ] || { echo "FAIL: v1 should keep a whole copy of .src/hero/, its link a link, no temp left"; exit 1; }
printf '<html><head></head><body>hero two</body></html>' > "$h/index.html"
o="$(DESIGN_KIT_SRC_CAP=10 $b "$h" --out-dir "$c")"
case "$o" in *"WARN: .src/hero/ is "*" bytes, over the 10-byte cap: v2 keeps no source copy"*) ;; *) echo "FAIL: a source over the cap should be named: $o"; exit 1 ;; esac
[ ! -e "$c/.versions/hero/v2.src" ] || { echo "FAIL: a source over the cap was copied"; exit 1; }
if [ "$(id -u)" != 0 ]; then
  printf '<html><head></head><body>hero three</body></html>' > "$h/index.html"; printf 'locked' > "$h/locked.txt"; chmod 000 "$h/locked.txt"
  o="$($b "$h" --out-dir "$c")"; chmod 600 "$h/locked.txt"; rm "$h/locked.txt"
  case "$o" in *"WARN: the copy of .src/hero/ failed"*"v3 keeps no source copy"*) ;; *) echo "FAIL: a copy that fails should be named: $o"; exit 1 ;; esac
  [ ! -e "$c/.versions/hero/v3.src" ] && [ -z "$(find "$c/.versions/hero" -maxdepth 1 -name '.tmp-*')" ] || { echo "FAIL: a copy that failed halfway left a vN.src or a temp folder"; exit 1; }
else echo "SKIP: running as root, an unreadable file cannot fail the copy"; printf '<html><head></head><body>hero three</body></html>' > "$h/index.html"; DESIGN_KIT_SRC_CAP=0 $b "$h" --out-dir "$c" --name hero >/dev/null; fi
printf '<html><head></head><body>hero four</body></html>' > "$tmp/copy/away/hero.html"; $b "$tmp/copy/away/hero.html" --out-dir "$c" >/dev/null 2>&1
python3 -I - "$c/hero.versions.json" <<'PY' || { echo "FAIL: the ledger should mark v1 alone as having a source copy"; exit 1; }
import json, sys
d = json.load(open(sys.argv[1])); assert [(e["v"], e["source"]) for e in d["versions"]] == [(1, True), (2, False), (3, False), (4, False)], d
PY
[ ! -e "$c/.versions/hero/v4.src" ] || { echo "FAIL: an input outside .src/hero/ kept a source copy"; exit 1; }
echo "ok: a version cut from a .src folder keeps a copy of it, within the cap"

# a folder's entry file: index.html, else its only .html or .md; none or several is refused by name
e="$tmp/entry"; mkdir -p "$e/idx" "$e/htm" "$e/md" "$e/none" "$e/two" "$e/htmonly"
printf '<p>from index</p>' > "$e/idx/index.html"; printf '<p>b</p>' > "$e/idx/b.html"
printf '<p>from htm</p>' > "$e/htm/index.htm"; printf '<p>the other page</p>' > "$e/htm/other.html"; printf '# Only\n' > "$e/md/notes.md"
printf 'x' > "$e/none/a.txt"; printf '<p>1</p>' > "$e/two/a.html"; printf '<p>2</p>' > "$e/two/b.html"; printf '<p>htm</p>' > "$e/htmonly/index.htm"
$b "$e/idx" --out-dir "$e/out" >/dev/null; $b "$e/htm" --out-dir "$e/out" >/dev/null; $b "$e/md" --out-dir "$e/out" >/dev/null
grep -q 'from index' "$e/out/idx.html" && grep -q 'the other page' "$e/out/other.html" && ! grep -q 'from htm' "$e/out/other.html" && grep -q '<h1>Only</h1>' "$e/out/notes.html" \
  || { echo "FAIL: a folder's entry should be its index.html, else its only .html or .md, never an index.htm"; exit 1; }
for d in none two htmonly; do
  set +e; err="$($b "$e/$d" --out-dir "$e/out" 2>&1)"; rc=$?; set -e
  [ "$rc" = 2 ] && [ "$err" = "artifact-bundle: no entry file in $e/$d" ] || { echo "FAIL: a folder with no single entry file should be refused by name (rc=$rc): $err"; exit 1; }
done
echo "ok: a folder's entry file is index.html, else its only .html or .md"


# an unchanged bundle puts back an artifact that was deleted, so --zip has a file to hold
g="$tmp/gone"; mkdir -p "$g"; printf '<html><head></head><body>gone</body></html>' > "$g/p.html"
$b "$g/p.html" --out-dir "$g/out" >/dev/null; rm "$g/out/p.html"
set +e; o="$($b "$g/p.html" --out-dir "$g/out" --zip 2>&1)"; rc=$?; set -e
case "$o" in *"v1 unchanged"*) ;; *) echo "FAIL: a bundle equal to v1 with its artifact gone should exit 0 and say unchanged (rc=$rc): $o"; exit 1 ;; esac
[ "$rc" = 0 ] && cmp -s "$g/out/p.html" "$g/out/.versions/p/v1.html" \
  && python3 -I -c 'import sys, zipfile; assert zipfile.ZipFile(sys.argv[1]).read("p.html") == open(sys.argv[2], "rb").read()' "$g/out/p.zip" "$g/out/.versions/p/v1.html" \
  || { echo "FAIL: an unchanged bundle should put back the deleted artifact with v1's bytes, and zip it"; exit 1; }
echo "ok: an unchanged bundle puts back a missing artifact"

# a bundle that died after its version file left the artifact at v1 and no v2 in the ledger: the next equal bundle puts both back
k="$tmp/crash"; mkdir -p "$k"; printf '<html><head></head><body>k1</body></html>' > "$k/k.html"
$b "$k/k.html" --out-dir "$k/out" >/dev/null; printf '<html><head></head><body>k2</body></html>' > "$k/k.html"
python3 -I -B - "$here/artifact-bundle.py" "$k/k.html" "$k/out" <<'PY' && [ -f "$k/out/.versions/k/v2.html" ] || { echo "FAIL: the test could not stop a bundle after its version file"; exit 1; }
import importlib.util, sys
spec = importlib.util.spec_from_file_location("ab", sys.argv[1]); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
class Crash(Exception):
    pass
def crash(*args):
    raise Crash()
m.versions._source_root = crash
try:
    m.main([sys.argv[2], "--out-dir", sys.argv[3]])
    sys.exit(1)
except Crash:
    pass
PY
set +e; o="$($b "$k/k.html" --out-dir "$k/out" 2>&1)"; rc=$?; set -e
case "$rc $o" in "0 "*"v2 unchanged"*) ;; *) echo "FAIL: a bundle equal to a v2 the ledger lacks should exit 0 and say v2 unchanged (rc=$rc): $o"; exit 1 ;; esac
python3 -I - "$k/out" <<'PY' || { echo "FAIL: an unchanged bundle should repair the artifact to v2 and the ledger to [1, 2]"; exit 1; }
import json, os, re, sys
out = sys.argv[1]; strip = lambda p: re.sub(rb'<meta\s+name="design-kit-(?:artifact|tokens)"[^>]*>\s*', b"", open(p, "rb").read(), flags=re.I)
assert strip(os.path.join(out, "k.html")) == strip(os.path.join(out, ".versions", "k", "v2.html"))
assert [e["v"] for e in json.load(open(os.path.join(out, "k.versions.json")))["versions"]] == [1, 2]
PY
echo "ok: an unchanged bundle repairs an artifact and ledger a crash left behind"

# the size walk of .src/<slug>/ failing (a file renamed away mid-walk) is the named copy failure: the version is still cut
w="$tmp/walk/out"; mkdir -p "$w/.src/walk"; printf '<p>walk</p>' > "$w/.src/walk/index.html"
python3 -I -B - "$here/versions.py" "$w" <<'PY' || { echo "FAIL: a source walk that fails should be a copy warning, the version cut"; exit 1; }
import importlib.util, json, os, sys
spec = importlib.util.spec_from_file_location("versions", sys.argv[1]); v = importlib.util.module_from_spec(spec); spec.loader.exec_module(v)
def walk(root):
    raise FileNotFoundError(2, "renamed away", os.path.join(root, "index.html"))
v._tree_bytes = walk
out, warnings = sys.argv[2], []
cut = v.add_version(out, "walk", "<html><head></head><body>walk</body></html>", None, os.path.join(out, ".src", "walk"), warnings)
assert (cut["version"], cut["unchanged"], cut["source_copied"]) == (1, False, False), cut
assert any("the copy of .src/walk/ failed" in w and "v1 keeps no source copy" in w for w in warnings), warnings
assert 'content="walk v1 ' in open(os.path.join(out, "walk.html")).read()
assert [(e["v"], e["source"]) for e in json.load(open(os.path.join(out, "walk.versions.json")))["versions"]] == [(1, False)]
assert not os.path.exists(os.path.join(out, ".versions", "walk", "v1.src"))
PY
echo "ok: a source walk that fails is a named copy failure, the version still cut"

# a script entry is compiled before the slug's lock by the esbuild found for its project, a stub here, as argv with no shell; a refusal writes nothing
py="$(command -v python3)"; rt="$(cd "$tmp" && pwd -P)"
rm -rf "$tmp/tmpd"; mkdir -p "$tmp/stub" "$tmp/tmpd" "$tmp/path"
ln -s "$py" "$tmp/path/python3"; ln -s "$(command -v git)" "$tmp/path/git"
{ printf '#!%s\n' "$py"; cat <<'PY'; } > "$tmp/stub/esbuild"
import json, os, subprocess, sys, time
if os.environ.get("STUB_LOG"):
    with open(os.environ["STUB_LOG"], "a") as fh:
        fh.write(json.dumps({"argv": sys.argv, "cwd": os.getcwd(), "stdin": os.path.realpath("/proc/self/fd/0")}) + "\n")
args = sys.argv[1:]
entry = next(a for a in args if not a.startswith("-"))
opt = lambda name: next(a.split("=", 1)[1] for a in args if a.startswith(name + "="))
outfile, metafile, mode = opt("--outfile"), opt("--metafile"), os.environ.get("STUB", "")
if os.environ.get("STUB_SLEEP"):
    with open(os.environ["STUB_PID"] + ".tmp", "w") as fh:
        fh.write("%d" % os.getpid())
    os.replace(os.environ["STUB_PID"] + ".tmp", os.environ["STUB_PID"])
    time.sleep(float(os.environ["STUB_SLEEP"]))
if os.environ.get("STUB_TOUCH"):
    with open(entry, "a") as fh:
        fh.write("\n")
if mode == "fail":
    lines = ['\u2718 [ERROR] Could not resolve "./missing" \u202e'] + ["error line %d" % n for n in range(2, 26)]
    sys.stderr.buffer.write("".join(line + "\n" for line in lines).encode("utf-8"))
    sys.exit(1)
if mode == "slow":
    child = subprocess.Popen(["sleep", "30"])
    with open(os.environ["STUB_PID"] + ".tmp", "w") as fh:
        fh.write("%d %d" % (os.getpid(), child.pid))
    os.replace(os.environ["STUB_PID"] + ".tmp", os.environ["STUB_PID"])
    time.sleep(30)
if mode == "noout":
    sys.exit(0)
with open(outfile, "w") as fh:
    fh.write('(()=>{const r={compiled:%s,by:%s};document.getElementById("root").textContent="compiled:"+r.compiled+" by "+r.by;})();'
             % (json.dumps(os.path.basename(entry)), json.dumps(sys.argv[0])))
    if os.environ.get("STUB_TOUCH"):
        fh.write("//%d" % os.path.getsize(entry))
if mode == "comment":
    with open(outfile, "w") as fh:
        fh.write('(()=>{const a="<!-- x",b="<script>",c=`<!--`,d=/<!--/u,e=/\\<!--/,f="\\<!--",g="\\\\<!--";document.getElementById("root").textContent=[a,b,c,d.test("<!--"),e.test("<!--"),f,g].join("|");})();')
if mode == "css":
    with open(os.path.splitext(outfile)[0] + ".css", "w") as fh:
        fh.write("main{color:#123}")
inputs = {os.path.relpath(entry): {"bytes": 1, "imports": []}}
if os.environ.get("STUB_INPUT"):
    inputs[os.environ["STUB_INPUT"]] = {"bytes": 1, "imports": []}
external = [{"path": os.environ["STUB_EXTERNAL"], "kind": "import-statement", "external": True}] if os.environ.get("STUB_EXTERNAL") else []
if mode != "nometa":
    with open(metafile, "w") as fh:
        json.dump({"inputs": inputs, "outputs": {os.path.relpath(outfile): {"imports": external}}}, fh)
PY
chmod +x "$tmp/stub/esbuild"
no_esb="artifact-bundle: no esbuild in this project: write the page as HTML, or add esbuild to the project (npm i -D esbuild)"
eb() { # eb [NAME=value ...] -- <bundler args>: the bundler with no esbuild or render variable or project folder inherited, its temp folders in $tmp/tmpd
  local vars=()
  while [ "$1" != -- ]; do vars+=("$1"); shift; done; shift
  env -u CLAUDE_PROJECT_DIR -u DESIGN_KIT_ESBUILD -u DESIGN_KIT_ESBUILD_S -u DESIGN_KIT_MERMAID_JS -u DESIGN_KIT_RENDER_S TMPDIR="$tmp/tmpd" "${vars[@]}" "$py" "$here/artifact-bundle.py" "$@"
}
proj() { # proj <name>: a new git project $p under $tmp/esb/, its entry folder $d named so a shell would run it, its empty out folder $o
  p="$tmp/esb/$1"; d="$p/src/sh \$(touch PWNED) x"; o="$p/out"
  mkdir -p "$d" "$o"; git -C "$p" init -q; printf 'export {};\n' > "$d/app.tsx"
}
clean() { [ -z "$(ls -A "$o")" ] && [ -z "$(ls -A "$tmp/tmpd")" ]; }
no_shell() { [ -z "$(find "$tmp" -name PWNED)" ] && [ ! -e PWNED ]; }

proj a
printf '// title: Revenue <board>\nimport { msg } from "./msg";\ndocument.getElementById("root").textContent = msg;\n' > "$d/app.tsx"
printf 'export const msg = "hi";\n' > "$d/msg.ts"
set +e; j="$(eb DESIGN_KIT_ESBUILD="$tmp/stub/esbuild" STUB_LOG="$tmp/esb.log" -- "$d/app.tsx" --out-dir "$o" --json)"; rc=$?; set -e
[ "$rc" = 0 ] || { echo "FAIL: a .tsx entry with a stub esbuild should exit 0 (rc=$rc): $j"; exit 1; }
"$py" -I - "$o/app.html" "$j" "$tmp/esb.log" "$tmp/stub/esbuild" "$d/app.tsx" "$p" "$tmp/tmpd" <<'PY' || { echo "FAIL: a .tsx entry should compile through the named esbuild as argv, cwd the project root, stdin /dev/null, into one titled script after #root"; exit 1; }
import json, os, re, sys
page_path, out, log, stub, entry, project, tmpd = sys.argv[1:]
page = open(page_path, encoding="utf-8").read()
assert re.search(r'<div id="root"></div>\n<script>\n[^\n]*compiled:"app\.tsx"', page), page
assert len(re.findall(r"<script", page, re.I)) == 1 and "import {" not in page, page
assert "<title>Revenue &lt;board&gt;</title>" in page, page
assert json.loads(out)["compiled"] == stub, out
rows = [json.loads(line) for line in open(log)]
assert len(rows) == 1, rows
argv = rows[0]["argv"]
work = os.path.dirname(argv[7].split("=", 1)[1])
assert os.path.dirname(work) == os.path.abspath(tmpd) and os.path.basename(work).startswith("dk-tool-"), argv
loaders = ["--loader:.%s=dataurl" % e for e in ("png", "jpg", "jpeg", "gif", "webp", "svg", "woff", "woff2", "ttf", "otf", "eot", "avif", "ico", "bmp")]
assert argv == [stub, "./" + os.path.relpath(os.path.realpath(entry), os.path.realpath(project)), "--bundle", "--format=iife", "--platform=browser", "--target=es2020", "--log-level=error",
                "--outfile=" + work + "/out.js", "--metafile=" + work + "/meta.json"] + loaders + ["--external:http://*", "--external:https://*", "--external://*"], argv
assert rows[0]["cwd"] == os.path.realpath(project), rows[0]
assert not os.path.isdir("/proc/self/fd") or rows[0]["stdin"] == "/dev/null", rows[0]
PY
no_shell && [ -z "$(ls -A "$tmp/tmpd")" ] || { echo "FAIL: a .tsx compile ran a shell or left its temp folder"; exit 1; }
echo "ok: a .tsx entry compiles through the esbuild DESIGN_KIT_ESBUILD names, as argv with no shell, cwd the project root and stdin /dev/null, into one inline script after #root, titled by its // title: line"

proj b
for f in b.ts c.js d.mjs; do printf 'export {};\n' > "$d/$f"; done
for f in b.ts d.mjs; do eb DESIGN_KIT_ESBUILD="$tmp/stub/esbuild" -- "$d/$f" --out-dir "$o" >/dev/null || { echo "FAIL: a $f entry should compile"; exit 1; }; done
eb DESIGN_KIT_ESBUILD="$tmp/stub/esbuild" STUB=css -- "$d/c.js" --out-dir "$o" >/dev/null || { echo "FAIL: a .js entry should compile"; exit 1; }
"$py" -I - "$o" <<'PY' || { echo "FAIL: .ts, .js and .mjs entries should compile as .tsx does, titled by their slug, a CSS file esbuild writes a style in the head"; exit 1; }
import os, sys
for slug, name in (("b", "b.ts"), ("c", "c.js"), ("d", "d.mjs")):
    page = open(os.path.join(sys.argv[1], slug + ".html"), encoding="utf-8").read()
    assert 'compiled:"%s"' % name in page and "<title>%s</title>" % slug in page, (slug, page)
    assert ("<style>\nmain{color:#123}\n</style>\n</head>" in page) == (slug == "c"), (slug, page)
PY
printf '# x\n' > "$d/x.mdx"
set +e; err="$(eb DESIGN_KIT_ESBUILD="$tmp/stub/esbuild" -- "$d/x.mdx" --out-dir "$o" 2>&1)"; rc=$?; set -e
[ "$rc" = 2 ] && [ "$err" = "artifact-bundle: an .mdx page is not bundled: write it as .md, or as a .tsx component" ] && [ ! -e "$o/x.html" ] && [ ! -e "$o/x.versions.json" ] \
  || { echo "FAIL: an .mdx page should be refused by its line, nothing written (rc=$rc): $err"; exit 1; }
mkdir -p "$p/a=b"; printf 'export {};\n' > "$p/a=b/app.tsx"; rm -f "$tmp/eq.log"
set +e; err="$(eb DESIGN_KIT_ESBUILD="$tmp/stub/esbuild" STUB_LOG="$tmp/eq.log" -- "$p/a=b/app.tsx" --out-dir "$o" 2>&1)"; rc=$?; set -e
[ "$rc" = 2 ] && [ "$err" = "artifact-bundle: an entry whose path holds = is not compiled, since esbuild reads it as out=in: $p/a=b/app.tsx; nothing was written" ] \
  && [ ! -e "$tmp/eq.log" ] && [ ! -e "$o/app.html" ] || { echo "FAIL: an entry whose path holds = should be refused by its line before esbuild runs (rc=$rc): $err"; exit 1; }
eqp="$tmp/esb/team=x/app"; mkdir -p "$eqp/src"; git -C "$eqp" init -q; printf 'export {};\n' > "$eqp/src/app.tsx"
eb DESIGN_KIT_ESBUILD="$tmp/stub/esbuild" STUB_LOG="$tmp/eq2.log" -- "$eqp/src/app.tsx" --out-dir "$eqp/out" >/dev/null \
  && "$py" -I -c 'import json, sys; argv = json.loads(open(sys.argv[1]).readline())["argv"]; assert argv[1] == "./src/app.tsx", argv' "$tmp/eq2.log" \
  || { echo "FAIL: an entry of a project under a folder whose name holds = should compile, passed to esbuild as ./src/app.tsx"; exit 1; }
echo "ok: .ts, .js and .mjs entries compile as .tsx does, a CSS file esbuild writes is inlined as a style, and .mdx and an entry path holding = under the project root are refused, an = above the root is not"

proj c
mkdir -p "$d/node_modules/.bin" "$p/node_modules/.bin"
for s in "$d/node_modules/.bin/esbuild" "$p/node_modules/.bin/esbuild" "$tmp/path/esbuild" "$tmp/stub/named"; do cp "$tmp/stub/esbuild" "$s"; chmod +x "$s"; done
uses() { # uses <esbuild> [NAME=value ...]: the lookup project's bundle, PATH only $tmp/path, names that esbuild in --json's compiled
  local want="$1"; shift
  eb PATH="$tmp/path" "$@" -- "$d/app.tsx" --out-dir "$o" --json \
    | "$py" -I -c 'import json, os, sys; got = json.load(sys.stdin)["compiled"]; sys.exit(0 if os.path.realpath(got) == os.path.realpath(sys.argv[1]) else "compiled: %s" % got)' "$want"
}
uses "$tmp/stub/named" DESIGN_KIT_ESBUILD="$tmp/stub/named" || { echo "FAIL: DESIGN_KIT_ESBUILD should beat every other esbuild"; exit 1; }
uses "$d/node_modules/.bin/esbuild" || { echo "FAIL: the entry folder's node_modules/.bin should beat the root's and PATH's"; exit 1; }
rm "$d/node_modules/.bin/esbuild"
uses "$p/node_modules/.bin/esbuild" || { echo "FAIL: the root's node_modules/.bin should be used when no folder between holds one"; exit 1; }
rm "$p/node_modules/.bin/esbuild"
uses "$tmp/path/esbuild" || { echo "FAIL: an esbuild on PATH should be used when no node_modules/.bin holds one"; exit 1; }
rm "$tmp/path/esbuild"
set +e; err="$(eb PATH="$tmp/path" DESIGN_KIT_ESBUILD="$tmp/stub/missing" -- "$d/app.tsx" --out-dir "$o" 2>&1)"; rc=$?; set -e
[ "$rc" = 2 ] && [ "$err" = "artifact-bundle: DESIGN_KIT_ESBUILD names no executable file: $tmp/stub/missing" ] \
  || { echo "FAIL: a DESIGN_KIT_ESBUILD that names no executable file should be refused by name (rc=$rc): $err"; exit 1; }
mkdir -p "$tmp/esb-out/sub" "$tmp/esb-out/node_modules/.bin" "$tmp/esb-else"; cp "$tmp/stub/esbuild" "$tmp/esb-out/node_modules/.bin/esbuild"
chmod +x "$tmp/esb-out/node_modules/.bin/esbuild"; printf 'export {};\n' > "$tmp/esb-out/sub/app.tsx"
set +e; err="$(cd "$tmp/esb-else" && eb PATH="$tmp/path" GIT_CEILING_DIRECTORIES="$rt" -- "$tmp/esb-out/sub/app.tsx" --out-dir "$tmp/esb-out/out" 2>&1)"; rc=$?; set -e
[ "$rc" = 2 ] && [ "$err" = "$no_esb" ] && [ ! -e "$tmp/esb-out/out" ] || { echo "FAIL: an entry outside the project should never search its own parents for esbuild (rc=$rc): $err"; exit 1; }
no_shell || { echo "FAIL: an esbuild found under a folder named like a command ran a shell"; exit 1; }
echo "ok: esbuild is found through DESIGN_KIT_ESBUILD, then node_modules/.bin from the entry's folder up to the project root, then PATH; an entry outside the project never searches its own parents"

proj d
set +e; err="$(eb PATH="$tmp/path" -- "$d/app.tsx" --out-dir "$o" 2>&1 >/dev/null)"; rc=$?; set -e
[ "$rc" = 2 ] && [ "$err" = "$no_esb" ] && clean || { echo "FAIL: with no esbuild a .tsx entry should exit 2 naming npm i -D esbuild and write nothing (rc=$rc): $err $(ls -A "$o")"; exit 1; }
echo "ok: with no esbuild a .tsx entry exits 2 naming npm i -D esbuild and writes nothing"

proj e
fails() { # fails <STUB mode> [NAME=value ...]: the stub esbuild in that mode compiles the entry; $rc and $err hold the bundle's exit and stderr
  local mode="$1"; shift
  set +e; err="$(eb DESIGN_KIT_ESBUILD="$tmp/stub/esbuild" STUB="$mode" "$@" -- "$d/app.tsx" --out-dir "$o" 2>&1 >/dev/null)"; rc=$?; set -e
}
gone() { # gone <pid file>: neither pid in it is alive within 3 s (a killed child is reaped a moment later)
  local x alive
  for _ in $(seq 30); do
    alive=0; for x in $(cat "$1"); do kill -0 "$x" 2>/dev/null && alive=1; done
    [ "$alive" = 0 ] && return 0; sleep 0.1
  done
  return 1
}
fails fail
"$py" -I - "$rc" "$err" <<'PY' && clean || { echo "FAIL: a failing esbuild should exit 2 with its first 20 lines escaped and write nothing (rc=$rc): $err"; exit 1; }
import sys
rc, err = sys.argv[1:]
lines = err.split("\n")
assert rc == "2" and len(lines) == 21, (rc, lines)
assert lines[0] == "artifact-bundle: esbuild failed (exit 1); nothing was written", lines[0]
assert all(line.startswith("  ") for line in lines[1:]), lines
assert lines[1] == '  \u2718 [ERROR] Could not resolve "./missing" \\u202e' and "\u202e" not in err, lines[1]
PY
rm -f "$tmp/esb.pid"; t0="$EPOCHREALTIME"
fails slow DESIGN_KIT_ESBUILD_S=1 STUB_PID="$tmp/esb.pid"
"$py" -I -c 'import sys; sys.exit(float(sys.argv[2].replace(",", ".")) - float(sys.argv[1].replace(",", ".")) >= 5)' "$t0" "$EPOCHREALTIME" \
  && [ "$rc" = 2 ] && [ "$err" = "artifact-bundle: esbuild ran past 1 s and was stopped; nothing was written" ] && gone "$tmp/esb.pid" && clean \
  || { echo "FAIL: an esbuild past its lowered timeout should exit 2 within 5 s, its group killed, nothing written (rc=$rc): $err"; exit 1; }
fails noout
[ "$rc" = 2 ] && [ "$err" = "artifact-bundle: esbuild wrote no output; nothing was written" ] && clean \
  || { echo "FAIL: an esbuild that writes nothing should exit 2 and write nothing (rc=$rc): $err"; exit 1; }
printf 'not a program\n' > "$tmp/stub/noexec"; chmod +x "$tmp/stub/noexec"
set +e; err="$(eb DESIGN_KIT_ESBUILD="$tmp/stub/noexec" -- "$d/app.tsx" --out-dir "$o" 2>&1 >/dev/null)"; rc=$?; set -e
[ "$rc" = 2 ] && [ "$err" = "artifact-bundle: esbuild could not run (Exec format error): $tmp/stub/noexec; nothing was written" ] && clean \
  || { echo "FAIL: an esbuild that cannot be run should exit 2 by name and write nothing (rc=$rc): $err"; exit 1; }
echo "ok: an esbuild that fails, runs past its lowered timeout or writes nothing exits 2 with its first 20 lines escaped, its group killed, no temp folder left and nothing written"

proj f; rm -f "$tmp/esb.pid"
env -u CLAUDE_PROJECT_DIR -u DESIGN_KIT_ESBUILD -u DESIGN_KIT_ESBUILD_S TMPDIR="$tmp/tmpd" DESIGN_KIT_ESBUILD="$tmp/stub/esbuild" STUB=slow STUB_PID="$tmp/esb.pid" \
  "$py" "$here/artifact-bundle.py" "$d/app.tsx" --out-dir "$o" >/dev/null 2>&1 & bp=$!
for _ in $(seq 100); do [ -s "$tmp/esb.pid" ] && break; sleep 0.1; done
[ -s "$tmp/esb.pid" ] || { echo "FAIL: the slow stub esbuild never started"; kill "$bp" 2>/dev/null; exit 1; }
kill -TERM "$bp"
for _ in $(seq 50); do kill -0 "$bp" 2>/dev/null || break; sleep 0.1; done
if kill -0 "$bp" 2>/dev/null; then echo "FAIL: SIGTERM did not end a bundle compiling within 5 s"; kill -KILL "$bp" $(cat "$tmp/esb.pid") 2>/dev/null; exit 1; fi
set +e; wait "$bp"; rc=$?; set -e
[ "$rc" != 0 ] && gone "$tmp/esb.pid" && clean || { echo "FAIL: SIGTERM during a compile should exit non-zero, kill esbuild's group, remove its temp folder and write nothing (rc=$rc)"; exit 1; }
echo "ok: SIGTERM during a compile kills esbuild's group, removes its temp folder and writes nothing"

en="$tmp/ent"; mkdir -p "$en/fx" "$en/wj" "$en/mixed" "$en/ij" "$en/both" "$en/two-scripts"; git -C "$en" init -q
for f in fx/index.tsx fx/util.ts wj/widget.jsx mixed/widget.jsx ij/index.jsx ij/index.tsx both/index.tsx two-scripts/a.ts two-scripts/b.js; do printf 'export {};\n' > "$en/$f"; done
printf '<p>from page.html</p>' > "$en/mixed/page.html"; printf '<p>from index.html</p>' > "$en/both/index.html"
ent() { eb DESIGN_KIT_ESBUILD="$tmp/stub/esbuild" STUB_LOG="$en/$1.log" -- "$en/$1" --out-dir "$en/out" "${@:2}" >/dev/null; }
for f in fx wj mixed ij both; do ent "$f" || { echo "FAIL: the folder $f/ should bundle"; exit 1; }; done
ent fx --name custom || { echo "FAIL: fx/ with --name custom should bundle"; exit 1; }
set +e; err="$(eb DESIGN_KIT_ESBUILD="$tmp/stub/esbuild" -- "$en/two-scripts" --out-dir "$en/out" 2>&1)"; rc=$?; set -e
[ "$rc" = 2 ] && [ "$err" = "artifact-bundle: no entry file in $en/two-scripts" ] || { echo "FAIL: a folder with two scripts and no page should have no entry (rc=$rc): $err"; exit 1; }
"$py" -I - "$en" <<'PY' || { echo "FAIL: a folder's entry should be index.html, then index.tsx, then index.jsx, then its only .html or .md, then its only script, an index.tsx named after its folder"; exit 1; }
import os, sys
en = sys.argv[1]
page = lambda slug: open(os.path.join(en, "out", slug + ".html"), encoding="utf-8").read()
names = sorted(n for n in os.listdir(os.path.join(en, "out")) if n.endswith(".html"))
assert names == ["both.html", "custom.html", "fx.html", "ij.html", "page.html", "widget.html"], names
assert 'compiled:"index.tsx"' in page("fx") and "<title>fx</title>" in page("fx"), page("fx")
assert 'compiled:"widget.jsx"' in page("widget"), page("widget")
assert "from page.html" in page("page") and "compiled:" not in page("page") and not os.path.exists(os.path.join(en, "mixed.log")), page("page")
assert 'compiled:"index.tsx"' in page("ij"), page("ij")
assert "from index.html" in page("both") and "compiled:" not in page("both") and not os.path.exists(os.path.join(en, "both.log")), page("both")
assert 'compiled:"index.tsx"' in page("custom"), page("custom")
PY
echo "ok: a folder's entry is index.html, then index.tsx, then index.jsx, then its only .html or .md, then, with neither, its only .tsx, .jsx, .ts or .js; index.tsx and index.jsx name their folder"

lk="$tmp/lk"; mkdir -p "$lk"; git -C "$lk" init -q
lkb() { # lkb [NAME=value ...]: bundles $lk/app.tsx with the stub esbuild, each run logged to $lk/stub.log
  eb DESIGN_KIT_ESBUILD="$tmp/stub/esbuild" STUB_LOG="$lk/stub.log" "$@" -- "$lk/app.tsx" --out-dir "$lk/out"
}
printf '// title: one\nexport {};\n' > "$lk/app.tsx"; lkb >/dev/null
printf '// title: two\nexport {};\n' > "$lk/app.tsx"; lkb >/dev/null
rm -f "$lk/stub.log" "$lk/stub.pid"
lkb STUB_SLEEP=3 STUB_PID="$lk/stub.pid" >/dev/null 2>"$lk/bg.err" & bp=$!
for _ in $(seq 100); do [ -s "$lk/stub.pid" ] && break; sleep 0.1; done
[ -s "$lk/stub.pid" ] || { echo "FAIL: the slow stub esbuild never started"; kill "$bp" 2>/dev/null; exit 1; }
set +e; rj="$(DESIGN_KIT_LOCK_WAIT=0.5 python3 "$here/versions.py" restore "$lk/out" app 1 --json 2>&1)"; rrc=$?; wait "$bp"; rc=$?; set -e
"$py" -I - "$rrc" "$rj" "$rc" "$lk" <<'PY' || { echo "FAIL: a restore during a slow compile should not be busy, and the bundle should compile once more and write v4 (restore rc=$rrc: $rj; bundle rc=$rc: $(cat "$lk/bg.err"))"; exit 1; }
import json, os, sys
rrc, rj, rc, lk = sys.argv[1:]
assert rrc == "0" and json.loads(rj)["version"] == 3, (rrc, rj)
assert rc == "0", rc
assert len(open(os.path.join(lk, "stub.log")).readlines()) == 2
assert [e["v"] for e in json.load(open(os.path.join(lk, "out", "app.versions.json")))["versions"]] == [1, 2, 3, 4]
PY
echo "ok: the slug's lock is not held while esbuild compiles: a restore meanwhile is not busy, and the bundle compiles once more before it writes"

kept() { "$py" -I -c 'import hashlib, os, sys
out = sys.argv[1]; rows = []
for p in [os.path.join(out, "app.html"), os.path.join(out, "app.versions.json")] + [os.path.join(d, n) for d, ds, fs in os.walk(os.path.join(out, ".versions", "app")) for n in ds + fs]:
    rows.append((p, hashlib.sha256(open(p, "rb").read()).hexdigest() if os.path.isfile(p) else "dir"))
print(sorted(rows))' "$lk/out"; }
before="$(kept)"; rm -f "$lk/stub.log"
set +e; err="$(lkb STUB_TOUCH=1 2>&1 >/dev/null)"; rc=$?; set -e
[ "$rc" = 2 ] && [ "$(printf '%s\n' "$err" | tail -n 1)" = "artifact-bundle: the source changed while it was bundled; run dk bundle again" ] \
  && [ "$(wc -l < "$lk/stub.log" | tr -d ' ')" = 2 ] && [ "$(kept)" = "$before" ] \
  || { echo "FAIL: a source that moves during both compiles should exit 2 after two compiles and write nothing (rc=$rc, $(wc -l < "$lk/stub.log") runs): $err"; exit 1; }
echo "ok: a source that moves during both compiles exits 2 and writes nothing"

# a compiled entry reads under its boundary alone, the project root or, outside a project, its own folder: the stub names one more input or a URL import
bd="$tmp/bd/proj"; mkdir -p "$bd/src" "$bd/node_modules/inside" "$tmp/bd/store" "$tmp/bd-free/sub" "$tmp/bd-else"; git -C "$bd" init -q
for f in "$bd/src/app.tsx" "$bd/node_modules/inside/index.js" "$tmp/bd/outside.js" "$tmp/bd/store/index.js" "$tmp/bd-free/sub/app.tsx" "$tmp/bd-free/other.js"; do printf 'export {};\n' > "$f"; done
ln -s "$tmp/bd/store" "$bd/node_modules/linked"
refused() { # refused <cwd> <line> [NAME=value ...] -- <bundler args>: from <cwd> the stub esbuild's bundle exits 2, its stderr exactly "artifact-bundle: <line>", no temp folder left
  local from="$1" want="$2"; shift 2
  set +e; err="$(cd "$from" && eb DESIGN_KIT_ESBUILD="$tmp/stub/esbuild" GIT_CEILING_DIRECTORIES="$rt" "$@" 2>&1 >/dev/null)"; rc=$?; set -e
  [ "$rc" = 2 ] && [ "$err" = "artifact-bundle: $want" ] && [ -z "$(ls -A "$tmp/tmpd")" ] || { echo "FAIL: want exit 2 and \"$want\", got rc=$rc: $err"; exit 1; }
}
outside="an import reads outside the project:"
refused "$tmp" "$outside $rt/bd/outside.js; nothing was written" STUB_INPUT=../outside.js -- "$bd/src/app.tsx" --out-dir "$bd/out"
refused "$tmp" "$outside $rt/bd/store/index.js; nothing was written" STUB_INPUT=node_modules/linked/index.js -- "$bd/src/app.tsx" --out-dir "$bd/out"
refused "$tmp" "$outside ns:virtual; nothing was written" STUB_INPUT=ns:virtual -- "$bd/src/app.tsx" --out-dir "$bd/out"
refused "$tmp" "esbuild wrote no metafile; nothing was written" STUB=nometa -- "$bd/src/app.tsx" --out-dir "$bd/out"
refused "$tmp/bd-else" "$outside $rt/bd-free/other.js; nothing was written" STUB_INPUT=../bd-free/other.js -- "$tmp/bd-free/sub/app.tsx" --out-dir "$tmp/bd-free/out"
[ ! -e "$bd/out" ] && [ ! -e "$tmp/bd-free/out" ] || { echo "FAIL: a refused compile wrote into its out folder"; exit 1; }
eb DESIGN_KIT_ESBUILD="$tmp/stub/esbuild" STUB_INPUT=node_modules/inside/index.js -- "$bd/src/app.tsx" --out-dir "$bd/in" >/dev/null \
  || { echo "FAIL: an entry in a project's subfolder should inline a file elsewhere under the project root"; exit 1; }
(cd "$tmp/bd-else" && eb DESIGN_KIT_ESBUILD="$tmp/stub/esbuild" GIT_CEILING_DIRECTORIES="$rt" -- "$tmp/bd-free/sub/app.tsx" --out-dir "$tmp/bd-free/out" >/dev/null) \
  && grep -q 'compiled:"app.tsx"' "$tmp/bd-free/out/app.html" || { echo "FAIL: an entry outside a project whose inputs stay in its own folder should bundle"; exit 1; }
echo "ok: a compiled entry inlines files under the project root alone, or its own folder outside a project; a file outside, a linked package included, exits 2 naming it"

url="imports from a URL cannot be bundled; add the package to the project or write the page as HTML:"
refused "$tmp" "$url https://esm.sh/x" STUB_EXTERNAL=https://esm.sh/x -- "$bd/src/app.tsx" --out-dir "$bd/out"
refused "$tmp" "$url https://esm.sh/y\\u202e" STUB_EXTERNAL="$("$py" -I -c 'print("https://esm.sh/y\u202e", end="")')" -- "$bd/src/app.tsx" --out-dir "$bd/out"
[ ! -e "$bd/out" ] || { echo "FAIL: a URL import wrote into its out folder"; exit 1; }
echo "ok: a compiled entry's import from a URL exits 2 naming it"

# an HTML page's module scripts are inlined as they are and their imports reported; esbuild never runs for them
mkdir -p "$tmp/mod"
cat > "$tmp/mod/page.html" <<'EOF'
<!doctype html><html><head><title>Modules</title></head><body>
<script type="module">import { a } from "./x.js"; import "lit"; const m = await import('./lazy.js');</script>
<script type="module" src="mod.js"></script>
<script type="module">console.log("plain")</script>
<script>import("not-a-module")</script>
</body></html>
EOF
printf 'export { b } from "./b.js";\n' > "$tmp/mod/mod.js"
mb() { # mb <name> [NAME=value ...]: bundles the page with PATH only $tmp/path into $tmp/mod/out, text to <name>.txt, --json to <name>.json
  local name="$1"; shift
  eb PATH="$tmp/path" "$@" -- "$tmp/mod/page.html" --out-dir "$tmp/mod/out" > "$tmp/mod/$name.txt" \
    && eb PATH="$tmp/path" "$@" -- "$tmp/mod/page.html" --out-dir "$tmp/mod/out" --json > "$tmp/mod/$name.json"
}
mb plain && mb stub DESIGN_KIT_ESBUILD="$tmp/stub/esbuild" STUB_LOG="$tmp/mod/stub.log" || { echo "FAIL: an HTML page with module scripts should bundle with no esbuild and with one"; exit 1; }
"$py" -I - "$tmp/mod" <<'PY' || { echo "FAIL: an HTML page's module scripts should be inlined as before and every import they hold reported, with esbuild or without, which never runs"; exit 1; }
import json, os, sys
mod = sys.argv[1]
want = ["./b.js", "./lazy.js", "./x.js", "lit"]
for name in ("plain", "stub"):
    text = open(os.path.join(mod, name + ".txt"), encoding="utf-8").read().splitlines()
    assert [l for l in text if l.startswith("unresolved-import:")] == ["unresolved-import: " + s for s in want], (name, text)
    assert json.load(open(os.path.join(mod, name + ".json")))["imports"] == want, name
stub = json.load(open(os.path.join(mod, "stub.json")))
assert stub["unchanged"] is True and stub["version"] == 1, stub
assert not os.path.exists(os.path.join(mod, "stub.log"))
page = open(os.path.join(mod, "out", "page.html"), encoding="utf-8").read()
for kept in ("<script type=\"module\">import { a } from \"./x.js\"; import \"lit\"; const m = await import('./lazy.js');</script>",
             '<script type="module" data-inlined="mod.js">\nexport { b } from "./b.js";\n\n</script>',
             '<script type="module">console.log("plain")</script>', '<script>import("not-a-module")</script>'):
    assert kept in page, (kept, page)
PY
echo "ok: an HTML page's module scripts are inlined as before and each import they hold is printed as unresolved-import:, with esbuild or without, which never runs for them"
printf '<!doctype html><html><head></head><body><script type="module">import "b\033[2J.js";</script><script src="https://x\033[2J.js"></script><a href="a\033[2J.html">a</a><img src="m\033[2J.png"></body></html>\n' > "$tmp/mod/esc.html"
o="$(eb PATH="$tmp/path" -- "$tmp/mod/esc.html" --out-dir "$tmp/mod/out")"
case "$o" in *$'\033'*) echo "FAIL: the bundler's own report printed a page's escape character raw: $o"; exit 1 ;; esac
for want in 'unresolved-import: b\u001b[2J.js' 'network: https://x\u001b[2J.js' 'unresolved-link: a\u001b[2J.html' 'WARN: media m\u001b[2J.png not found'; do
  grep -qxF -- "$want" <<<"$o" || { echo "FAIL: a report line holding an escape character should print escaped, as $want: $o"; exit 1; }
done
echo "ok: the bundler's own report prints its unresolved-import:, network:, unresolved-link: and WARN: lines with hidden characters escaped"

# Mermaid fences: rendered to inline SVG before the slug's lock in one headless browser, or kept as code with a diagram: line; TMPDIR is $tmp/tmpd throughout
dg="$tmp/dg"; mkdir -p "$dg"
printf '#!/bin/sh\nexit 1\n' > "$tmp/stub/browser-dies"
printf '#!/bin/sh\necho started >> "%s"\nexit 1\n' "$dg/started" > "$tmp/stub/browser-logs"
chmod +x "$tmp/stub/browser-dies" "$tmp/stub/browser-logs"
fences() { # fences <file> <source>...: a .md page holding one mermaid fence per source, in order
  local f="$1"; shift
  { printf '# Diagrams\n'; for s in "$@"; do printf '\n%s\n%s\n%s\n' '```mermaid' "$s" '```'; done; } > "$f"
}
empty() { [ -z "$(ls -A "$tmp/tmpd")" ]; }
dline() { printf '%s\n' "$1" | grep '^diagram:' || true; }
fences "$dg/two.md" $'flowchart LR\n  A --> B' $'flowchart LR\n  C --> D'
set +e; o="$(eb DESIGN_KIT_BROWSER=/nonexistent -- "$dg/two.md" --out-dir "$dg/out")"; rc=$?
j="$(eb DESIGN_KIT_BROWSER=/nonexistent -- "$dg/two.md" --out-dir "$dg/out" --json)"; jrc=$?; set -e
[ "$rc $jrc" = "0 0" ] && [ "$(dline "$o")" = "diagram: not rendered (no browser found); draw it as SVG per references/diagrams.md" ] && empty \
  && "$py" -I - "$dg/out/two.html" "$j" <<'PY' || { echo "FAIL: with no browser both fences should stay code with one no-browser line, --json listing both as not rendered (rc=$rc $jrc): $o"; exit 1; }
import json, sys
page = open(sys.argv[1], encoding="utf-8").read()
assert page.count('<pre><code class="language-mermaid">') == 2 and "<figure" not in page, page
d = json.loads(sys.argv[2])["diagrams"]
assert [(x["n"], x["rendered"]) for x in d] == [(1, False), (2, False)], d
PY
set +e; o="$(eb DESIGN_KIT_BROWSER="$tmp/stub/browser-dies" -- "$dg/two.md" --out-dir "$dg/out")"; rc=$?; set -e
[ "$rc" = 0 ] && case "$(dline "$o")" in "diagram: not rendered (the browser failed: "*")") true ;; *) false ;; esac && empty \
  || { echo "FAIL: a browser that fails should keep every fence with one browser-failed line, exit 0 and leave nothing in TMPDIR (rc=$rc): $o $(ls -A "$tmp/tmpd")"; exit 1; }
set +e; o="$(eb DESIGN_KIT_BROWSER="$tmp/stub/browser-logs" -- "$dg/two.md" --out-dir "$dg/out" --deadline-s 1.5)"; rc=$?; set -e
[ "$rc" = 0 ] && [ "$(dline "$o")" = "diagram: not rendered (diagrams render at the next dk bundle)" ] && [ ! -e "$dg/started" ] && empty \
  || { echo "FAIL: with under a second left before the hook's deadline every fence should stay code for the next dk bundle and no browser start (rc=$rc): $o"; exit 1; }
set +e; o="$(eb DESIGN_KIT_BROWSER="$tmp/stub/browser-logs" DESIGN_KIT_MERMAID_JS="$dg/none.js" -- "$dg/two.md" --out-dir "$dg/out")"; rc=$?; set -e
[ "$rc" = 0 ] && [ "$(dline "$o")" = "diagram: not rendered ($dg/none.js cannot be read: No such file or directory)" ] && [ ! -e "$dg/started" ] && empty \
  || { echo "FAIL: a mermaid.js that cannot be read should keep every fence with its line and start no browser (rc=$rc): $o"; exit 1; }
set +e; o="$(eb DESIGN_KIT_BROWSER="$tmp/stub/browser-logs" DESIGN_KIT_MERMAID_JS="$dg/none$(printf '\342\200\256').js" -- "$dg/two.md" --out-dir "$dg/out")"; rc=$?; set -e
[ "$rc" = 0 ] && [ "$(dline "$o")" = "diagram: not rendered ($dg/none\u202e.js cannot be read: No such file or directory)" ] \
  || { echo "FAIL: the bundler's own report should print a diagram: line with hidden characters escaped (rc=$rc): $o"; exit 1; }
printf '<!doctype html><html><head><title>Sample</title></head><body>\n<pre class="mermaid">flowchart LR\n  A --&gt; B</pre>\n<pre><code class="language-mermaid">flowchart LR\n  X --&gt; Y</code></pre>\n</body></html>\n' > "$dg/sample.html"
printf '# Raw\n\n<pre class="mermaid">flowchart LR; A --&gt; B</pre>\n' > "$dg/raw.md"
printf '# Capital\n\n```Mermaid\nflowchart LR\n  A --> B\n```\n' > "$dg/capital.md"
set +e; jh="$(eb DESIGN_KIT_BROWSER=/nonexistent -- "$dg/sample.html" --out-dir "$dg/out" --json)"; hrc=$?
jr="$(eb DESIGN_KIT_BROWSER=/nonexistent -- "$dg/raw.md" --out-dir "$dg/out" --json)"; mrc=$?
jk="$(eb DESIGN_KIT_BROWSER=/nonexistent -- "$dg/capital.md" --out-dir "$dg/out" --json)"; krc=$?; set -e
[ "$hrc $mrc $krc" = "0 0 0" ] && "$py" -I - "$jh" "$jr" "$jk" <<'PY' || { echo "FAIL: an HTML page's fences should be its pre.mermaid alone, a .md's its mermaid fences, in any case, and pre.mermaid lines (rc=$hrc $mrc $krc): $jh $jr $jk"; exit 1; }
import json, sys
for given in sys.argv[1:]:
    assert [d["n"] for d in json.loads(given)["diagrams"]] == [1], given
PY
echo "ok: with no browser, one that fails, or no time left before the hook's deadline, every Mermaid fence stays code with its diagram: line, printed escaped, and nothing is left behind; an HTML page's language-mermaid sample is never a fence, a .md's pre.mermaid line and a fence tagged Mermaid in any case are"

if ! bash "$here/board-export.sh" --which >/dev/null 2>&1; then
  [ "${DESIGN_KIT_REQUIRE_BROWSER:-}" != 1 ] || { echo "FAIL: no Chromium-family browser found (DESIGN_KIT_REQUIRE_BROWSER=1)"; exit 1; }
  echo "SKIP: no Chromium-family browser — Mermaid was rendered on the no-browser path only"
else
  real="$(bash "$here/board-export.sh" --which | tail -n 1)"
  printf '#!/usr/bin/env bash\necho start >> %q\nexec %q "$@"\n' "$dg/starts" "$real" > "$tmp/stub/browser-counts"; chmod +x "$tmp/stub/browser-counts"
  starts() { [ "$(wc -l < "$dg/starts" | tr -d ' ')" = 1 ]; }
  fences "$dg/kinds.md" $'flowchart LR\n  A[Start] --> B{Check}\n  B --> C[Done]' $'sequenceDiagram\n  Alice->>Bob: Hi\n  Bob-->>Alice: Hello\n  Alice->>Bob: Bye' \
    $'stateDiagram-v2\n  [*] --> Idle\n  Idle --> Busy\n  Busy --> [*]' $'classDiagram\n  Animal <|-- Dog\n  Animal <|-- Cat\n  Animal : +name\n  Dog : +bark()' \
    $'timeline\n  title Releases\n  2024 : One\n  2025 : Two\n  2026 : Three' $'sequenceDiagram\n  Carol->>Dan: Ping\n  Dan-->>Carol: Pong\n  Carol->>Dan: Done'
  rm -f "$dg/starts"
  set +e; j="$(eb DESIGN_KIT_BROWSER="$tmp/stub/browser-counts" -- "$dg/kinds.md" --out-dir "$dg/out" --json)"; rc=$?; set -e
  [ "$rc" = 0 ] && starts && empty && "$py" -I - "$dg/out/kinds.html" "$j" "$here/../vendor/mermaid/mermaid.min.js" <<'PY' \
    || { echo "FAIL: five kinds through the vendored mermaid.js should render light and dark in one browser, no foreignObject, ids unique, no runtime (rc=$rc): $(printf '%s' "$j" | head -c 2000)"; exit 1; }
import collections, json, re, sys
page = open(sys.argv[1], encoding="utf-8").read()
runtime = open(sys.argv[3], encoding="utf-8").read()
figures = re.findall(r'<figure class="diagram">(.*?)</figure>', page, re.S)
assert len(figures) == 6 and len(re.findall(r"<svg", page)) == 12, (len(figures), len(re.findall(r"<svg", page)))
assert page.count("<details>") == 6 and page.count("<style data-dk-diagrams>") == 1, page.count("<details>")
assert not re.search("foreignobject", page, re.I) and "mermaid.initialize" not in page and not re.search("<script", page, re.I)
assert runtime[len(runtime) // 2:len(runtime) // 2 + 200] not in page and runtime[:200] not in page
for f in figures:
    light = re.search(r'^<div class="dk-light">(.*?)</div><div class="dk-dark">(.*?)</div><details>', f, re.S)
    assert light and light.group(1).count("<svg") == 1 and light.group(2).count("<svg") == 1, f[:300]
    dark = light.group(2)
    assert dark != light.group(1) and re.search(r"#ecebe6|rgb\(236, 235, 230\)", dark, re.I), dark[:300]
    assert all(x.startswith("dk-diagram-") for x in re.findall(r'(?<![\w-])id="([^"]*)"', f)), f[:300]
ids = collections.Counter(re.findall(r'(?<![\w-])id="([^"]*)"', page))
assert not [x for x, n in ids.items() if n > 1], [x for x, n in ids.items() if n > 1]
d = json.loads(sys.argv[2])["diagrams"]
assert len(d) == 6 and all(x["rendered"] and x["line"] is None for x in d), d
PY
  echo "ok: a flowchart, a sequenceDiagram, a stateDiagram-v2, a classDiagram, a timeline and a second sequenceDiagram render through the vendored mermaid.js in one browser, light and dark, with no foreignObject, every id unique and no Mermaid runtime in the page"
  TMPDIR="$tmp/tmpd" "$py" -I - "$here/render-check.py" "$dg/out/kinds.html" <<'PY' || { echo "FAIL: each figure should show its .dk-dark SVG and hide its .dk-light one under a dark preference, and the reverse under light"; exit 1; }
import importlib.util, pathlib, sys, time
spec = importlib.util.spec_from_file_location("rc", sys.argv[1]); rc = importlib.util.module_from_spec(spec); spec.loader.exec_module(rc)
ch = rc.Chrome(rc.find_browser()[0], time.monotonic() + 60)
shown = {}
try:
    for theme in ("light", "dark"):
        tid, sid = ch.open(800, 600, ch.sealed(), theme=theme)
        ch.call("Page.navigate", {"url": pathlib.Path(sys.argv[2]).as_uri()}, sid)
        assert ch.wait_for(sid, "Page.loadEventFired", 20), theme
        shown[theme] = ch.evaluate(sid, "[...document.querySelectorAll('figure.diagram')].map(f => getComputedStyle(f.querySelector('.dk-light')).display + ' ' + getComputedStyle(f.querySelector('.dk-dark')).display)", 10)
        ch.close_target(tid, sid)
finally:
    ch.close()
assert shown == {"light": ["block none"] * 6, "dark": ["none block"] * 6}, shown
PY
  echo "ok: under a dark preference each figure shows its dark SVG alone, under light its light SVG alone"
  printf '<!doctype html><html><head><title>One</title></head><body>\n<pre class="mermaid">flowchart LR\n  A --&gt; B</pre>\n</body></html>\n' > "$dg/one.html"
  rm -f "$dg/starts"
  eb DESIGN_KIT_BROWSER="$tmp/stub/browser-counts" -- "$dg/one.html" --out-dir "$dg/out" >/dev/null && starts && empty && "$py" -I - "$dg/out/one.html" <<'PY' \
    || { echo "FAIL: an HTML page's pre.mermaid should render once, in one figure, with no dark copy and no swap style"; exit 1; }
import re, sys
page = open(sys.argv[1], encoding="utf-8").read()
assert page.count('<figure class="diagram">') == 1 and len(re.findall(r"<svg", page)) == 1, page
assert "dk-dark" not in page and "data-dk-diagrams" not in page and 'class="mermaid"' not in page and "foreignObject" not in page, page
assert '<pre><code class="language-mermaid">flowchart LR\n  A --&gt; B</code></pre>' in page, page
PY
  TMPDIR="$tmp/tmpd" "$py" -I - "$here/render-check.py" "$dg/out/one.html" <<'PY' && empty || { echo "FAIL: under a dark preference an HTML page's pre.mermaid should show its one SVG in mermaid's default theme on a transparent background"; exit 1; }
import importlib.util, pathlib, sys, time
spec = importlib.util.spec_from_file_location("rc", sys.argv[1]); rc = importlib.util.module_from_spec(spec); spec.loader.exec_module(rc)
ch = rc.Chrome(rc.find_browser()[0], time.monotonic() + 60)
try:
    tid, sid = ch.open(800, 600, ch.sealed(), theme="dark")
    ch.call("Page.navigate", {"url": pathlib.Path(sys.argv[2]).as_uri()}, sid)
    assert ch.wait_for(sid, "Page.loadEventFired", 20)
    got = ch.evaluate(sid, "(() => { const s = [...document.querySelectorAll('figure.diagram svg')]; const r = s[0] && s[0].querySelector('.node rect'); return [matchMedia('(prefers-color-scheme: dark)').matches, s.map(x => getComputedStyle(x).display !== 'none'), s[0] && getComputedStyle(s[0]).backgroundColor, r && getComputedStyle(r).fill]; })()", 10)
    ch.close_target(tid, sid)
finally:
    ch.close()
assert got == [True, [True], "rgba(0, 0, 0, 0)", "rgb(236, 236, 255)"], got
PY
  echo "ok: an HTML page's pre.mermaid renders once in mermaid's default theme, with no dark copy, and under a dark preference shows that SVG on a transparent background"
  fences "$dg/labels.md" $'sequenceDiagram\n  Alice->>Bob: set online=true' $'flowchart LR\n  A[JavaScript: React] --> B["url(https://x) @import href=x onclick=y()"]'
  set +e; j="$(eb -- "$dg/labels.md" --out-dir "$dg/out" --json)"; rc=$?; set -e
  [ "$rc" = 0 ] && empty && "$py" -I - "$dg/out/labels.html" "$j" <<'PY' || { echo "FAIL: labels that read like handlers, schemes or imports should render as text (rc=$rc): $j"; exit 1; }
import json, re, sys
page = open(sys.argv[1], encoding="utf-8").read()
assert [d["rendered"] for d in json.loads(sys.argv[2])["diagrams"]] == [True, True], sys.argv[2]
drawn = "".join(re.findall(r'<div class="dk-light">(.*?)</div><div class="dk-dark">', page, re.S))
for label in ("set online=true", "JavaScript:", "url(https://x)", "@import", "onclick=y()"):
    assert label in drawn, label
PY
  echo "ok: labels reading set online=true, JavaScript: React, url(https://…), @import and onclick=… render as text, the refusal list never reading text"

  proj comment
  eb DESIGN_KIT_ESBUILD="$tmp/stub/esbuild" STUB=comment -- "$d/app.tsx" --out-dir "$o" >/dev/null || { echo "FAIL: a compiled entry holding <!-- and <script should bundle"; exit 1; }
  TMPDIR="$tmp/tmpd" "$py" -I - "$here/render-check.py" "$o/app.html" <<'PY' || { echo "FAIL: a compiled bundle holding '<!-- x' and '<script>' in its strings should run in the page, every string as written"; exit 1; }
import importlib.util, pathlib, sys, time
spec = importlib.util.spec_from_file_location("rc", sys.argv[1]); rc = importlib.util.module_from_spec(spec); spec.loader.exec_module(rc)
ch = rc.Chrome(rc.find_browser()[0], time.monotonic() + 60)
try:
    tid, sid = ch.open(800, 600, ch.sealed())
    ch.call("Page.navigate", {"url": pathlib.Path(sys.argv[2]).as_uri()}, sid)
    assert ch.wait_for(sid, "Page.loadEventFired", 20)
    got = ch.evaluate(sid, "document.getElementById('root') && document.getElementById('root').textContent", 10)
    ch.close_target(tid, sid)
finally:
    ch.close()
assert got == "<!-- x|<script>|<!--|true|true|<!--|\\<!--", got
PY
  echo "ok: a compiled bundle holding <!-- and <script in a string, a template literal, a /u regex and after a backslash runs, each as written"

  cat > "$tmp/stub-mermaid.js" <<'JS'
window.mermaid = {
  initialize(c) {},
  render(id, src) {
    const word = src.trim().split(/\s+/)[0];
    const svgs = {
      "case:ok": '<svg id="ID"><defs><marker id="arrowhead"/></defs><path marker-end="url(#arrowhead)"/><use href="#arrowhead"/><text>ok</text><style>#arrowhead{fill:blue}</style></svg>',
      "case:script": '<svg id="ID"><script>x()</script></svg>',
      "case:onload": '<svg id="ID" onload="x()"></svg>',
      "case:js": '<svg id="ID"><a href="javascript:x()"><text>x</text></a></svg>',
      "case:fo": '<svg id="ID"><foreignObject><div>x</div></foreignObject></svg>',
      "case:href": '<svg id="ID"><image href="https://x.example/a.png"/></svg>',
      "case:xlink": '<svg id="ID"><use xlink:href="//x.example/s.svg#a"/></svg>',
      "case:url1": '<svg id="ID"><rect fill="url(http://x.example/a)"/></svg>',
      "case:url2": "<svg id=\"ID\"><rect style=\"fill:url('https://x.example/a')\"/></svg>",
      "case:url3": '<svg id="ID"><rect style=\'fill:url("//x.example/a")\'/></svg>',
      "case:url4": '<svg id="ID"><rect style="fill:url( data:image/png;base64,AA)"/></svg>',
      "case:import": '<svg id="ID"><style>@import "x.css";</style></svg>',
      "case:twice": '<svg id="ID"><g id="ID"/></svg>',
      "case:slash": '<svg id="ID"><animate/onbegin=alert(1) attributeName=x dur=1s/></svg>',
      "case:quoted": '<svg id="ID"><g a="1"onclick="x()"/></svg>',
      "case:href1": "<svg id=\"ID\"><image href='https://x.example/a.png'/></svg>",
      "case:href2": '<svg id="ID"><use xlink:href=//x.example/s.svg#a /></svg>',
      "case:esc1": '<svg id="ID"><style>.a{fill:url(\\68ttps://x.example/a)}</style></svg>',
      "case:esc2": '<svg id="ID"><style>@\\69mport "https://x.example/a.css";</style></svg>',
      "case:ent": '<svg id="ID"><rect style="fill:&#x75;rl(https://x.example/a)"/></svg>',
      "case:imgset": '<svg id="ID"><style>.a{background:image-set("https://x.example/p.png" 1x)}</style></svg>',
      "case:comment": '<svg id="ID"><!-- x --><text>ok</text></svg>',
      "case:unclosed": '<svg id="ID"><style>.a{fill:red}</svg>',
      "case:where": '<svg id="ID"><text>WHERE</text></svg>',
      "case:imgtag": '<svg id="ID"><img src="https://x.example/p.png"/></svg>',
      "case:set": '<svg id="ID"><set attributeName="href" to="//x.example/a.png"/></svg>',
      "case:values": '<svg id="ID"><animate attributeName="href" values="#a;https://x.example/a.png"/></svg>',
      "case:crlf": '<svg id="ID"><style>.a{background:u\\72\r\nl(https://x.example/p.png)}</style></svg>',
      "case:label": '<svg id="ID"><g id="node"/><text>id="node" and url(#node)</text></svg>',
    };
    const svg = (w) => ({svg: svgs[w].split("ID").join(id)});
    if (word === "case:error") return Promise.reject(new Error("bad diagram"));
    if (word === "case:hang") return new Promise(() => {});
    if (word === "case:slow") return new Promise((done) => setTimeout(() => done(svg("case:ok")), 3000));
    if (word === "case:img") return new Promise((done) => { const i = new Image(); i.onload = i.onerror = () => done(svg("case:ok")); i.src = src.trim().split(/\s+/)[1]; });
    if (word === "case:where") return Promise.resolve({svg: svg(word).svg.replace("WHERE", location.protocol)});
    return Promise.resolve(svg(word));
  },
};
JS
  stub() { eb DESIGN_KIT_MERMAID_JS="$tmp/stub-mermaid.js" "$@"; }
  fences "$dg/refused.md" case:script case:onload case:js case:fo case:href case:xlink case:url1 case:url2 case:url3 case:url4 case:import case:twice case:error
  set +e; j="$(stub -- "$dg/refused.md" --out-dir "$dg/out" --json)"; rc=$?; set -e
  [ "$rc" = 0 ] && empty && "$py" -I - "$dg/out/refused.html" "$j" <<'PY' || { echo "FAIL: every refused SVG should keep its fence as code with its line, in page order (rc=$rc): $j"; exit 1; }
import json, sys
page = open(sys.argv[1], encoding="utf-8").read()
assert page.count('<pre><code class="language-mermaid">') == 13 and "<figure" not in page and "<svg" not in page, page
want = ["its SVG holds <script", "its SVG holds an on…= handler", "its SVG holds javascript:", "its SVG holds foreignObject",
        "its SVG holds an href to https://x.example/a.png", "its SVG holds an href to //x.example/s.svg#a"] \
    + ["its SVG holds url() with a scheme or //"] * 4 + ["its SVG holds @import", "its SVG repeats the id dk-diagram-12-light", "mermaid: bad diagram"]
got = [d["line"] for d in json.loads(sys.argv[2])["diagrams"]]
assert got == ["%d not rendered (%s)" % (n, w) for n, w in enumerate(want, 1)], got
PY
  fences "$dg/refused2.md" case:slash case:quoted case:href1 case:href2 case:esc1 case:esc2 case:ent case:imgset case:comment case:unclosed case:imgtag case:set case:values case:crlf
  set +e; j="$(stub -- "$dg/refused2.md" --out-dir "$dg/out" --json)"; rc=$?; set -e
  [ "$rc" = 0 ] && empty && "$py" -I - "$dg/out/refused2.html" "$j" <<'PY' || { echo "FAIL: a handler after / or a quote, a single-quoted or unquoted href, an escaped or entity-encoded url() or @import, image-set, markup the check does not read, an <img>, an address in to= or values= and an escape split by CRLF should each keep its fence as code (rc=$rc): $j"; exit 1; }
import json, sys
page = open(sys.argv[1], encoding="utf-8").read()
assert page.count('<pre><code class="language-mermaid">') == 14 and "<figure" not in page and "<svg" not in page, page
want = ["its SVG holds an on…= handler"] * 2 + ["its SVG holds an href to https://x.example/a.png", "its SVG holds an href to //x.example/s.svg#a",
        "its SVG holds url() with a scheme or //", "its SVG holds @import", "its SVG holds url() with a scheme or //",
        "its SVG holds a quoted URL with a scheme or //"] + ["its SVG holds markup this check does not read"] * 2 \
    + ["its SVG holds <img>, not an SVG element", "its SVG holds to= naming //x.example/a.png", "its SVG holds values= naming https://x.example/a.png",
       "its SVG holds url() with a scheme or //"]
got = [d["line"] for d in json.loads(sys.argv[2])["diagrams"]]
assert got == ["%d not rendered (%s)" % (n, w) for n, w in enumerate(want, 1)], got
PY
  echo "ok: the refusal list keeps a fence as code for <script, an on…= handler (after a space, / or a quote), javascript:, foreignObject, an element SVG does not define, an href in any quoting, an address in any other attribute, every url() form (an escape split by CRLF too), a quoted URL, @import (escaped or not), a repeated id and markup it does not read, each with its line"

  fences "$dg/ids.md" case:ok case:ok
  set +e; j="$(stub -- "$dg/ids.md" --out-dir "$dg/out" --json)"; rc=$?; set -e
  [ "$rc" = 0 ] && empty && "$py" -I - "$dg/out/ids.html" "$j" <<'PY' || { echo "FAIL: ids inside a rendered SVG should carry its render id, their references with them (rc=$rc): $j"; exit 1; }
import collections, json, re, sys
page = open(sys.argv[1], encoding="utf-8").read()
assert all(d["rendered"] for d in json.loads(sys.argv[2])["diagrams"]) and page.count('<figure class="diagram">') == 2, page
light = re.search(r'<div class="dk-light">(.*?)</div>', page, re.S).group(1)
for want in ('id="dk-diagram-1-light-arrowhead"', "url(#dk-diagram-1-light-arrowhead)", 'href="#dk-diagram-1-light-arrowhead"', "#dk-diagram-1-light-arrowhead{"):
    assert want in light, (want, light)
ids = collections.Counter(re.findall(r'(?<![\w-])id="([^"]*)"', page))
assert not [x for x, n in ids.items() if n > 1], ids
PY
  echo "ok: ids inside a rendered SVG are prefixed with its render id, with their url(#…), href and style references"

  fences "$dg/label.md" case:label case:label
  set +e; j="$(stub -- "$dg/label.md" --out-dir "$dg/out" --json)"; rc=$?; set -e
  [ "$rc" = 0 ] && empty && "$py" -I - "$dg/out/label.html" "$j" <<'PY' || { echo "FAIL: an id= in a label's text should stay as written, neither rewritten nor read as a repeated id (rc=$rc): $j"; exit 1; }
import json, sys
page = open(sys.argv[1], encoding="utf-8").read()
assert [d["rendered"] for d in json.loads(sys.argv[2])["diagrams"]] == [True, True], sys.argv[2]
assert page.count('<text>id="node" and url(#node)</text>') == 4, page
assert all('<g id="dk-diagram-%d-%s-node"/>' % (n, v) in page for n in (1, 2) for v in ("light", "dark")), page
PY
  echo "ok: an id= or url(#…) in a label's text stays as the label wrote it, and no diagram is refused for it"

  "$py" -I -c 'import http.server, os, sys
class Hit(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        with open(sys.argv[1], "a") as fh:
            fh.write(self.path + "\n")
        self.send_response(204)
        self.end_headers()
    def log_message(self, *args):
        pass
server = http.server.HTTPServer(("127.0.0.1", 0), Hit)
with open(sys.argv[2] + ".tmp", "w") as fh:
    fh.write(str(server.server_port))
os.replace(sys.argv[2] + ".tmp", sys.argv[2])
server.serve_forever()' "$dg/hits" "$dg/port" & lp=$!
  for _ in $(seq 50); do [ -s "$dg/port" ] && break; sleep 0.1; done
  [ -s "$dg/port" ] || { echo "FAIL: the loopback listener never started"; exit 1; }
  at="http://127.0.0.1:$(cat "$dg/port")"
  fences "$dg/img.md" "$(printf 'flowchart LR\n  A@{ img: "%s/mermaid", h: 60, constraint: "on" }' "$at")"
  fences "$dg/net.md" "case:img $at/stub" case:where
  set +e; eb -- "$dg/img.md" --out-dir "$dg/out" >/dev/null; irc=$?; j="$(stub -- "$dg/net.md" --out-dir "$dg/out" --json)"; rc=$?; set -e
  kill "$lp" 2>/dev/null || true; wait "$lp" 2>/dev/null || true; lp=
  [ "$irc $rc" = "0 0" ] && [ ! -s "$dg/hits" ] && empty && "$py" -I - "$dg/out/net.html" "$j" <<'PY' \
    || { echo "FAIL: the render browser should reach no listener of this machine and run mermaid.js in about:blank (rc=$irc $rc, requests: $(cat "$dg/hits" 2>/dev/null)): $j"; exit 1; }
import json, sys
page = open(sys.argv[1], encoding="utf-8").read()
assert [d["rendered"] for d in json.loads(sys.argv[2])["diagrams"]] == [True, True], sys.argv[2]
assert "<text>about:</text>" in page, page
PY
  echo "ok: an image node of the vendored mermaid.js and a stub's new Image() reach no listener on 127.0.0.1, and the render runs in about:blank, not a file:// page"

  oks=(); for _ in $(seq 21); do oks+=(case:ok); done; fences "$dg/many.md" "${oks[@]}"
  fences "$dg/cap.md" case:hang case:ok; fences "$dg/late.md" case:hang
  set +e; jm="$(stub -- "$dg/many.md" --out-dir "$dg/out" --json)"; mrc=$?
  t0="$EPOCHREALTIME"; jc="$(stub DESIGN_KIT_RENDER_S=3 -- "$dg/cap.md" --out-dir "$dg/out" --json)"; crc=$?; t1="$EPOCHREALTIME"
  jl="$(stub -- "$dg/late.md" --out-dir "$dg/out" --json --deadline-s 4)"; lrc=$?; set -e
  [ "$mrc $crc $lrc" = "0 0 0" ] && empty && "$py" -I - "$jm" "$jc" "$jl" "$t0" "$t1" "$dg/out" <<'PY' \
    || { echo "FAIL: the 21st diagram, a lowered cap and the hook's deadline should each keep their fences with their line (rc=$mrc $crc $lrc): $jc $jl"; exit 1; }
import json, os, sys
many, cap, late = (json.loads(a)["diagrams"] for a in sys.argv[1:4])
assert [d["rendered"] for d in many] == [True] * 20 + [False] and many[20]["line"] == "21 not rendered (a page renders at most 20 diagrams)", many
assert float(sys.argv[5].replace(",", ".")) - float(sys.argv[4].replace(",", ".")) < 10
assert [d["line"] for d in cap] == ["%d not rendered (the page's 3 s render cap ran out)" % n for n in (1, 2)], cap
assert [d["line"] for d in late] == ["not rendered (diagrams render at the next dk bundle)"], late
for slug, kept in (("cap", 2), ("late", 1)):
    assert open(os.path.join(sys.argv[6], slug + ".html"), encoding="utf-8").read().count('<pre><code class="language-mermaid">') == kept, slug
PY
  echo "ok: the 21st diagram stays code, a render cut by the lowered cap keeps its fences and says so, and one the hook's deadline cuts keeps them for the next dk bundle"

  # the hook's deadline counts from the bundle's start: a fenced page rendered once more, its source moved during the first render, gets only what is left
  rd="$dg/retry"; mkdir -p "$rd"; fences "$rd/page.md" case:hang
  env -u CLAUDE_PROJECT_DIR -u DESIGN_KIT_RENDER_S TMPDIR="$tmp/tmpd" DESIGN_KIT_MERMAID_JS="$tmp/stub-mermaid.js" "$py" -I -B - "$here/artifact-bundle.py" "$rd/page.md" "$rd/out" "$tmp/tmpd" <<'PY' && empty \
    || { echo "FAIL: a fenced page whose source moved during its render should be bundled once more within the hook's deadline, its fence kept for the next dk bundle, not given up"; exit 1; }
import contextlib, importlib.util, io, json, os, signal, sys, threading, time
spec = importlib.util.spec_from_file_location("ab", sys.argv[1]); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
page, out, tmpd = sys.argv[2:]
moved = []
class GaveUp(BaseException):
    pass
def give_up(*_):
    raise GaveUp("gave up after 4 s")
def move():
    while not any(n.startswith("dk-check-") for n in os.listdir(tmpd)):
        time.sleep(0.02)
    with open(page, "a") as fh:
        fh.write("\n")
    moved.append(True)
threading.Thread(target=move, daemon=True).start()
signal.signal(signal.SIGALRM, give_up)
signal.alarm(4)
said = io.StringIO()
with contextlib.redirect_stdout(said):
    m.main([page, "--out-dir", out, "--json", "--deadline-s", "4"])
signal.alarm(0)
d = json.loads(said.getvalue())["diagrams"]
assert moved and [x["line"] for x in d] == ["not rendered (diagrams render at the next dk bundle)"], (moved, d)
assert open(os.path.join(out, "page.html"), encoding="utf-8").read().count('<pre><code class="language-mermaid">') == 1
PY
  echo "ok: a fenced page bundled once more after its source moved renders within what is left of the hook's deadline, its fence kept for the next dk bundle"

  src=(); for n in $(seq 20); do src+=("$(printf 'flowchart LR\n  N%dA --> N%dB' "$n" "$n")"); done; fences "$dg/twenty.md" "${src[@]}"
  rm -f "$dg/starts"; t0="$EPOCHREALTIME"
  set +e; j="$(eb DESIGN_KIT_BROWSER="$tmp/stub/browser-counts" -- "$dg/twenty.md" --out-dir "$dg/out" --json)"; rc=$?; set -e
  took="$("$py" -I -c 'import sys; print("%.1f" % (float(sys.argv[2].replace(",", ".")) - float(sys.argv[1].replace(",", "."))))' "$t0" "$EPOCHREALTIME")"
  [ "$rc" = 0 ] || { echo "FAIL: the 20-diagram page exited $rc: $j"; exit 1; }
  echo "bundle diagrams $took"
  kept="$(printf '%s' "$j" | "$py" -I -c 'import json, sys; print(sum(not d["rendered"] for d in json.load(sys.stdin)["diagrams"]))')"
  if [ "$kept" != 0 ]; then echo "FAIL: kill-trigger: a 20-diagram page kept $kept fences as code; render light and dark in one mermaid.render pass with CSS-variable colours (spec Approach)"; exit 1; fi
  if ! "$py" -I -c 'import sys; sys.exit(float(sys.argv[1]) > 90)' "$took"; then echo "FAIL: kill-trigger: a 20-diagram page took $took s; render light and dark in one mermaid.render pass with CSS-variable colours (spec Approach)"; exit 1; fi
  starts && empty || { echo "FAIL: a page of 20 diagrams should start one browser and leave nothing in TMPDIR"; exit 1; }
  echo "ok: a page of 20 diagrams renders in one browser within 90 s"

  ld="$dg/lock"; mkdir -p "$ld"
  printf '# one\n' > "$ld/page.md"; eb DESIGN_KIT_BROWSER=/nonexistent -- "$ld/page.md" --out-dir "$ld/out" >/dev/null
  printf '# two\n' > "$ld/page.md"; eb DESIGN_KIT_BROWSER=/nonexistent -- "$ld/page.md" --out-dir "$ld/out" >/dev/null
  fences "$ld/page.md" case:slow
  stub -- "$ld/page.md" --out-dir "$ld/out" --json > "$ld/bundle.json" 2> "$ld/bg.err" & bp=$!
  for _ in $(seq 100); do ls -A "$tmp/tmpd" | grep -q '^dk-check-' && break; sleep 0.1; done
  set +e; rj="$(DESIGN_KIT_LOCK_WAIT=0.5 "$py" "$here/versions.py" restore "$ld/out" page 1 --json 2>&1)"; rrc=$?
  rendering="$(ls -A "$tmp/tmpd" | grep -c '^dk-check-')"; wait "$bp"; rc=$?; set -e
  "$py" -I - "$rrc" "$rj" "$rendering" "$rc" "$ld" <<'PY' && empty || { echo "FAIL: a restore while diagrams render should not be busy, and the bundle should render once more and write v4 (restore rc=$rrc: $rj; rendering $rendering; bundle rc=$rc: $(cat "$ld/bg.err"))"; exit 1; }
import json, os, sys
rrc, rj, rendering, rc, ld = sys.argv[1:]
assert rrc == "0" and json.loads(rj)["version"] == 3, (rrc, rj)
assert rendering == "1" and rc == "0", (rendering, rc)
assert [d["rendered"] for d in json.load(open(os.path.join(ld, "bundle.json")))["diagrams"]] == [True]
assert [e["v"] for e in json.load(open(os.path.join(ld, "out", "page.versions.json")))["versions"]] == [1, 2, 3, 4]
PY
  echo "ok: the slug lock is free while diagrams render (a dk restore of another version is not Busy)"

  pgrep -f -- "--user-data-dir=$tmp/tmpd/" >/dev/null 2>&1 && { echo "FAIL: a render browser is still running: $(pgrep -af -- "--user-data-dir=$tmp/tmpd/" | head -3)"; exit 1; }
  empty || { echo "FAIL: diagram rendering left something in TMPDIR: $(ls -A "$tmp/tmpd")"; exit 1; }
fi

echo "PASS artifact-bundle.test.sh"
