#!/usr/bin/env bash
# Drives artifact-publish.sh against a bare remote: dry run vs --push, the orphan branch and its index, --version N and its refusals (no such version, one in a linked versions folder, a name another artifact holds), the publish record (a stale branch file refused unless --force, committed blobs compared under core.autocrlf, recorded only after a push that succeeded), a link on the branch replaced, never followed; the source repo untouched; no attribution trailer.
# Misses: the github.com and gitlab.com URLs it prints, a remote over the network, two publishes of one slug at once, a .gitattributes filter on the pages branch.
# Why, limits, history: rationale/derivations/plugin-design-kit.md § plugins/design-kit/scripts/__tests__/artifact-publish.test.sh
set -euo pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_SYSTEM=/dev/null

git init -q -b main "$tmp/repo"
git -C "$tmp/repo" -c user.name=t -c user.email=t@x commit -q --allow-empty -m init
git init -q --bare "$tmp/remote.git"
git -C "$tmp/repo" remote add origin "$tmp/remote.git"
git -C "$tmp/repo" -c user.name=t -c user.email=t@x push -q origin main
echo dirty > "$tmp/repo/scratch.txt"
head_before="$(git -C "$tmp/repo" rev-parse HEAD)"
mkdir -p "$tmp/repo/.cc-artifacts/design-kit/artifacts"
printf '<!doctype html><html><head><title>First page</title></head><body>one</body></html>' > "$tmp/repo/.cc-artifacts/design-kit/artifacts/first.html"
printf '<!doctype html><html><head><title>Second page</title></head><body>two</body></html>' > "$tmp/repo/.cc-artifacts/design-kit/artifacts/second.html"

cd "$tmp/repo"
out="$(GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@x GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@x bash "$here/artifact-publish.sh" .cc-artifacts/design-kit/artifacts/first.html)"
case "$out" in *"not pushed"*) ;; *) echo "FAIL: dry run output: $out"; exit 1 ;; esac
git ls-remote --heads origin design-kit-pages | grep -q . && { echo "FAIL: pushed without --push"; exit 1; }

out="$(GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@x GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@x bash "$here/artifact-publish.sh" .cc-artifacts/design-kit/artifacts/first.html --push)"
case "$out" in *"pushed design-kit-pages to origin"*) ;; *) echo "FAIL: push output: $out"; exit 1 ;; esac
git ls-remote --heads origin design-kit-pages | grep -q . || { echo "FAIL: branch not on remote"; exit 1; }
git fetch -q origin design-kit-pages
git show FETCH_HEAD:artifacts/first.html | grep -q 'First page' || { echo "FAIL: artifact missing on branch"; exit 1; }
git show FETCH_HEAD:index.html | grep -q '<a href="artifacts/first.html">First page</a>' || { echo "FAIL: index missing entry"; exit 1; }
git show FETCH_HEAD:.nojekyll >/dev/null 2>&1 || { echo "FAIL: .nojekyll"; exit 1; }
git log -1 --format=%B FETCH_HEAD | grep -qiE 'co-authored-by|generated with' && { echo "FAIL: attribution trailer"; exit 1; }
[ "$(git show FETCH_HEAD --format=%P -s)" = "" ] || { echo "FAIL: first commit should be an orphan root"; exit 1; }

GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@x GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@x bash "$here/artifact-publish.sh" .cc-artifacts/design-kit/artifacts/second.html --push >/dev/null
git fetch -q origin design-kit-pages
git show FETCH_HEAD:index.html | grep -q 'artifacts/first.html' || { echo "FAIL: index lost first"; exit 1; }
git show FETCH_HEAD:index.html | grep -q 'artifacts/second.html' || { echo "FAIL: index missing second"; exit 1; }
[ "$(git rev-list --count FETCH_HEAD)" = 2 ] || { echo "FAIL: second publish should extend the branch"; exit 1; }
pub() { GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@x GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@x bash "$here/artifact-publish.sh" "$@"; }
vd=.cc-artifacts/design-kit/artifacts/.versions/first; mkdir -p "$vd"
printf '<!doctype html><html><head><title>First page, v1</title></head><body>one, v1</body></html>' > "$vd/v1.html"
out="$(pub .cc-artifacts/design-kit/artifacts/first.html --version 1 --push 2>&1)" || { echo "FAIL: --version 1 --push exited non-zero: $out"; exit 1; }
case "$out" in *"committed artifacts/first-v1.html on design-kit-pages"*) ;; *) echo "FAIL: --version 1 output: $out"; exit 1 ;; esac
git fetch -q origin design-kit-pages
git show FETCH_HEAD:artifacts/first-v1.html | cmp -s - "$vd/v1.html" || { echo "FAIL: artifacts/first-v1.html is not version 1"; exit 1; }
git show FETCH_HEAD:artifacts/first.html | cmp -s - .cc-artifacts/design-kit/artifacts/first.html || { echo "FAIL: a version publish changed the live artifact"; exit 1; }
git show FETCH_HEAD:index.html | grep -q '<a href="artifacts/first-v1.html">First page, v1</a>' || { echo "FAIL: index missing the version"; exit 1; }
ln -s ../../first.html "$vd/v3.html"
for c in "2:first has no version 2" "0:--version takes a version number, 1 or more (got 0)" "x:--version takes a version number, 1 or more (got x)" \
  "3:first has no version 3" ":--version takes a version number, 1 or more (got )"; do
  set +e; err="$(pub .cc-artifacts/design-kit/artifacts/first.html --version "${c%%:*}" --push 2>&1)"; rc=$?; set -e
  [ "$rc" = 2 ] && [ "$err" = "artifact-publish: ${c#*:}" ] || { echo "FAIL: --version '${c%%:*}' should exit 2 with its reason (rc=$rc): $err"; exit 1; }
done
rm "$vd/v3.html"
echo "ok: --version N publishes the version beside the live artifact"
mkdir -p "$tmp/vout/first"; printf '<!doctype html><html><head><title>SECRET</title></head><body>PRIVATE-KEY</body></html>' > "$tmp/vout/first/v1.html"
vs=.cc-artifacts/design-kit/artifacts/.versions; pages="$(git ls-remote origin refs/heads/design-kit-pages)"
for f in "$vs" "$vd"; do
  mv "$f" "$tmp/folder.kept"; ln -s "$tmp/vout${f#"$vs"}" "$f"
  set +e; err="$(pub .cc-artifacts/design-kit/artifacts/first.html --version 1 --push 2>&1)"; rc=$?; set -e
  rm "$f"; mv "$tmp/folder.kept" "$f"
  [ "$rc" = 2 ] && [ "$err" = "artifact-publish: first has no version 1" ] && [ "$(git ls-remote origin refs/heads/design-kit-pages)" = "$pages" ] \
    || { echo "FAIL: a linked versions folder is never published ($f a link, rc=$rc): $err"; exit 1; }
done
echo "ok: a linked versions folder is never published"

A=.cc-artifacts/design-kit/artifacts
sha() { sha256sum "$1" | cut -d' ' -f1; }
recsha() { python3 -I "$here/versions.py" published "$A" "$1" | python3 -I -c 'import json, sys; r = json.load(sys.stdin); print(r["sha256"] if r else "none")'; }
theirs() {
  rm -rf "$tmp/other"; git clone -q --branch design-kit-pages "$tmp/remote.git" "$tmp/other"
  printf '<!doctype html><html><head><title>Theirs</title></head><body>%s, from another clone</body></html>' "$1" > "$tmp/other/artifacts/$1.html"
  git -C "$tmp/other" add -A && git -C "$tmp/other" -c user.name=o -c user.email=o@x commit -qm theirs && git -C "$tmp/other" push -q origin HEAD:design-kit-pages
}
bundle() { printf '<!doctype html><html><head><title>%s</title></head><body>%s</body></html>' "$1" "$2" > "$1-src.html"; python3 "$here/artifact-bundle.py" "$1-src.html" --out-dir "$A" --name "$1" >/dev/null; }
bundle live 'live, v1'
[ "$(recsha live)" = none ] || { echo "FAIL: a fresh ledger should hold no publish record"; exit 1; }
pub "$A/live.html" >/dev/null
[ "$(recsha live)" = none ] || { echo "FAIL: a dry run wrote the publish record"; exit 1; }
out="$(pub "$A/live.html" --push 2>&1)"
case "$out" in *"note:"*) echo "FAIL: a first publish with no file on the branch should print no note: $out"; exit 1 ;; esac
v1="$(sha "$A/live.html")"
[ "$(recsha live)" = "$v1" ] || { echo "FAIL: the first push should record the bytes it pushed"; exit 1; }
theirs live
ref="$(git ls-remote origin refs/heads/design-kit-pages)"
set +e; err="$(pub "$A/live.html" --push 2>&1 >/dev/null)"; rc=$?; set -e
[ "$rc" = 4 ] || { echo "FAIL: a stale publish should exit 4 (rc=$rc): $err"; exit 1; }
case "$err" in *"is not what this project last published"*) ;; *) echo "FAIL: a stale publish should say why: $err"; exit 1 ;; esac
[ "$(git ls-remote origin refs/heads/design-kit-pages)" = "$ref" ] || { echo "FAIL: a refused publish moved the branch"; exit 1; }
bundle live 'live, v2'
pub "$A/live.html" --version 1 --push >/dev/null || { echo "FAIL: a version publish should not be stale-checked"; exit 1; }
git fetch -q origin design-kit-pages
git show FETCH_HEAD:artifacts/live.html | cmp -s - "$tmp/other/artifacts/live.html" || { echo "FAIL: a version publish changed the branch's live file"; exit 1; }
[ "$(recsha live)" = "$v1" ] || { echo "FAIL: a version publish moved the publish record"; exit 1; }
pub "$A/live.html" --force --push >/dev/null
git fetch -q origin design-kit-pages
git show FETCH_HEAD:artifacts/live.html | cmp -s - "$A/live.html" || { echo "FAIL: --force should put the local page on the branch"; exit 1; }
v2="$(sha "$A/live.html")"
[ "$(recsha live)" = "$v2" ] || { echo "FAIL: --force should record the bytes it pushed"; exit 1; }
bundle live 'live, v3'
printf '#!/bin/sh\nexit 1\n' > "$tmp/remote.git/hooks/pre-receive"; chmod +x "$tmp/remote.git/hooks/pre-receive"
set +e; pub "$A/live.html" --push >/dev/null 2>&1; rc=$?; set -e
rm "$tmp/remote.git/hooks/pre-receive"
[ "$rc" != 0 ] || { echo "FAIL: a push the remote rejects should exit non-zero"; exit 1; }
[ "$(recsha live)" = "$v2" ] || { echo "FAIL: a rejected push moved the publish record"; exit 1; }
bundle early 'early'
theirs early
out="$(pub "$A/early.html" --push)"
printf '%s\n' "$out" | grep -q '^artifact-publish: note:' || { echo "FAIL: no record and a file on the branch should print a note: $out"; exit 1; }
[ "$(recsha early)" = "$(sha "$A/early.html")" ] || { echo "FAIL: a first publish over a file on the branch should record the bytes it pushed"; exit 1; }
echo "ok: a stale pages publish is refused unless --force, and recorded only after a push that succeeded"
git config core.autocrlf true
bundle crlf "$(printf 'line one\nline two')"
pub "$A/crlf.html" --push >/dev/null 2>&1
set +e; out="$(pub "$A/crlf.html" --push 2>&1)"; rc=$?; set -e
git config --unset core.autocrlf
[ "$rc" = 0 ] && case "$out" in *refused*) false ;; esac || { echo "FAIL: republishing an unchanged page under core.autocrlf should not be stale (rc=$rc): $out"; exit 1; }
echo "ok: an unchanged page is not stale under line-ending conversion"
bundle landing-v2 'another landing'
pub "$A/landing-v2.html" --push >/dev/null
bundle landing 'landing, v1'; bundle landing 'landing, v2'
git fetch -q origin design-kit-pages; held="$(git rev-parse FETCH_HEAD:artifacts/landing-v2.html)"
set +e; err="$(pub "$A/landing.html" --version 2 --push 2>&1)"; rc=$?; set -e
[ "$rc" = 2 ] && [ "$err" = "artifact-publish: landing-v2 is also the name of another artifact, not version 2 of landing; nothing was written" ] \
  || { echo "FAIL: a version publish under another artifact's name should exit 2 naming both (rc=$rc): $err"; exit 1; }
git fetch -q origin design-kit-pages
[ "$(git rev-parse FETCH_HEAD:artifacts/landing-v2.html)" = "$held" ] || { echo "FAIL: a refused version publish changed the branch's artifacts/landing-v2.html"; exit 1; }
echo "ok: a version publish never takes another artifact's name"

# a symbolic link on the pages branch is replaced, never followed: not the page, index.html, .nojekyll, nor artifacts/ itself; a linked artifacts/*.html stays out of index.html
o="$tmp/outside"; mkdir -p "$o/dir"; printf 'keep' > "$o/victim.html"; printf 'keepidx' > "$o/idx.html"; printf '<title>SECRET</title>' > "$o/secret.html"
git clone -q --branch design-kit-pages "$tmp/remote.git" "$tmp/linker"
(cd "$tmp/linker" && ln -sfn "$o/victim.html" artifacts/live.html && ln -sfn "$o/idx.html" index.html && ln -sfn "$o/nj" .nojekyll && ln -s "$o/secret.html" artifacts/zz.html \
  && git add -A && git -c user.name=o -c user.email=o@x commit -qm links && git push -q origin HEAD:design-kit-pages)
out="$(pub "$A/live.html" --push)"
case "$out" in *"artifact-publish: note: design-kit-pages held artifacts/live.html as a symbolic link"*) ;; *) echo "FAIL: a linked page on the branch should be named: $out"; exit 1 ;; esac
[ "$(cat "$o/victim.html")" = keep ] && [ "$(cat "$o/idx.html")" = keepidx ] && [ ! -e "$o/nj" ] || { echo "FAIL: the publisher wrote through a link on the branch"; exit 1; }
git fetch -q origin design-kit-pages
[ "$(git ls-tree FETCH_HEAD artifacts/live.html index.html .nojekyll | awk '$1 == "100644"' | wc -l)" = 3 ] || { echo "FAIL: the page, index.html and .nojekyll should be plain files on the branch"; exit 1; }
[ "$(git show FETCH_HEAD:artifacts/live.html | sha256sum | cut -d' ' -f1)" = "$(sha "$A/live.html")" ] || { echo "FAIL: the branch should hold the local page"; exit 1; }
git show FETCH_HEAD:index.html | grep -q SECRET && { echo "FAIL: index.html read a title through a link"; exit 1; }
(cd "$tmp/linker" && git fetch -q origin design-kit-pages && git reset -q --hard FETCH_HEAD && git rm -rq artifacts && ln -s "$o/dir" artifacts \
  && git add -A && git -c user.name=o -c user.email=o@x commit -qm dirlink && git push -q origin HEAD:design-kit-pages)
pub "$A/live.html" --push >/dev/null
[ -z "$(ls -A "$o/dir")" ] || { echo "FAIL: the publisher wrote through a linked artifacts/"; exit 1; }
git fetch -q origin design-kit-pages
[ "$(git ls-tree FETCH_HEAD artifacts | awk '{print $2}')" = tree ] || { echo "FAIL: artifacts/ should be a plain folder on the branch"; exit 1; }
echo "ok: a symbolic link on the pages branch is replaced, never followed"

[ "$(git rev-parse --abbrev-ref HEAD)" = main ] || { echo "FAIL: source branch changed"; exit 1; }
[ "$(git rev-parse HEAD)" = "$head_before" ] || { echo "FAIL: source HEAD moved"; exit 1; }
[ "$(cat scratch.txt)" = dirty ] || { echo "FAIL: working tree touched"; exit 1; }
git worktree list | grep -q design-kit-pages && { echo "FAIL: scratch worktree left behind"; exit 1; }
git branch --list design-kit-pages | grep -q . && { echo "FAIL: pages branch left in the source repo"; exit 1; }

echo "PASS artifact-publish.test.sh"
