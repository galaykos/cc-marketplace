#!/usr/bin/env bash
# artifact-publish.sh <artifact.html> [--version N] [--branch design-kit-pages] [--remote origin] [--force] [--push] — puts one artifact (with --version N, its version N as artifacts/<slug>-vN.html) on an orphan pages branch in a scratch worktree, regenerates index.html and commits; pushes ONLY with --push, never force-pushes, never touches your branch, index or working tree; prints the Pages URL it expects for github.com or gitlab.com and never turns Pages on.
# Refuses (exit 4) a live artifact whose ledger's publish record names other bytes than the branch's committed artifacts/<slug>.html, unless --force; with no record and a file there it publishes and says so; the record is written through versions.py only after a push that succeeded. A symbolic link the branch holds at artifacts/, the page, index.html or .nojekyll is removed and a plain one written in its place, with a note, never followed; a linked artifacts/*.html is left out of index.html. Exit 2 usage, not .html, no such version, a version name (<slug>-vN) another artifact beside it holds; 3 no git repo or remote.
# Misses: a version publish and a page with no ledger are not checked for staleness, nor a version name held on the branch alone; two publishes of one slug at once are not locked against each other (git refuses the second push when the branch moved after its fetch); a link elsewhere on the branch is kept as a link. Harness: scripts/__tests__/artifact-publish.test.sh.
# Why, limits, history: rationale/derivations/plugin-design-kit.md § plugins/design-kit/scripts/artifact-publish.sh
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"

artifact=""; branch="design-kit-pages"; remote="origin"; push=0; version=""; force=0
while [ $# -gt 0 ]; do
  case "$1" in
    --branch) branch="$2"; shift ;;
    --remote) remote="$2"; shift ;;
    --push) push=1 ;;
    --force) force=1 ;;
    --version) version="${2:-}"
      case "$version" in ''|0*|*[!0-9]*|??????????*) echo "artifact-publish: --version takes a version number, 1 or more (got $version)" >&2; exit 2 ;; esac
      shift ;;
    -h|--help) sed -n '2,4p' "$0"; exit 0 ;;
    -*) echo "artifact-publish: unknown flag $1" >&2; exit 2 ;;
    *) artifact="$1" ;;
  esac
  shift
done
[ -n "$artifact" ] || { echo "artifact-publish: usage: artifact-publish.sh <artifact.html> [--branch B] [--remote R] [--version N] [--force] [--push]" >&2; exit 2; }
[ -f "$artifact" ] || { echo "artifact-publish: no such file: $artifact" >&2; exit 2; }
case "$artifact" in *.html|*.htm) ;; *) echo "artifact-publish: $artifact is not an .html artifact" >&2; exit 2 ;; esac
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "artifact-publish: not inside a git repository" >&2; exit 3; }
git remote get-url "$remote" >/dev/null 2>&1 || { echo "artifact-publish: no remote named '$remote'" >&2; exit 3; }

artifact_abs="$(cd "$(dirname "$artifact")" && pwd)/$(basename "$artifact")"
slug="$(basename "$artifact" .html)"; slug="${slug%.htm}"
name="$slug"; src="$artifact_abs"; ledger_dir="$(dirname "$artifact_abs")"; record=""
if [ -n "$version" ]; then
  vdir="$(dirname "$artifact_abs")/.versions"; src="$vdir/$slug/v$version.html"
  if [ -L "$vdir" ] || [ -L "$vdir/$slug" ] || [ -L "$src" ] || [ ! -f "$src" ]; then echo "artifact-publish: $slug has no version $version" >&2; exit 2; fi
  name="$slug-v$version"
  if [ -e "$ledger_dir/$name.versions.json" ] || [ -e "$ledger_dir/$name.html" ]; then
    echo "artifact-publish: $name is also the name of another artifact, not version $version of $slug; nothing was written" >&2; exit 2
  fi
fi
if [ -z "$version" ] && [ -f "$ledger_dir/$slug.versions.json" ]; then
  if ! record="$(python3 -I "$here/versions.py" published "$ledger_dir" "$slug")"; then
    [ "$force" = 1 ] || { echo "artifact-publish: could not read the publish record of $slug; nothing published (--force publishes without it)" >&2; exit 4; }
    record=null
  fi
fi
root="$(git rev-parse --show-toplevel)"
wt="$(mktemp -d "${TMPDIR:-/tmp}/design-kit-pages.XXXXXX")"
scratch="design-kit-pages-scratch-$$"
cleanup() {
  git -C "$root" worktree remove --force "$wt" >/dev/null 2>&1 || rm -rf "$wt"
  git -C "$root" branch -D "$scratch" >/dev/null 2>&1 || true
}
trap cleanup EXIT

# Detached or on a throwaway orphan name: the source repo never gains a
# `<branch>` ref, so a dry run followed by a real run cannot collide.
if git -C "$root" fetch --quiet "$remote" "$branch" 2>/dev/null; then
  git -C "$root" worktree add --quiet --detach "$wt" FETCH_HEAD
else
  git -C "$root" worktree add --quiet --detach "$wt"
  git -C "$wt" checkout --quiet --orphan "$scratch"
  git -C "$wt" rm -rfq --cached . >/dev/null 2>&1 || true
  find "$wt" -mindepth 1 -maxdepth 1 ! -name .git -exec rm -rf {} +
fi

# rm -f on a link removes the link, not its target; artifacts goes first, so a linked folder is gone before its page is looked at
for p in artifacts "artifacts/$name.html" index.html .nojekyll; do
  if [ -L "$wt/$p" ]; then rm -f "$wt/$p"; echo "artifact-publish: note: $branch held $p as a symbolic link; it is replaced, never followed"; fi
done
# committed blobs on both sides: core.autocrlf rewrites the checked-out file, never the blob
blob_sha() { git -C "$wt" cat-file blob "HEAD:$1" | python3 -I -c 'import hashlib, sys; print(hashlib.sha256(sys.stdin.buffer.read()).hexdigest())'; }
if [ -n "$record" ] && [ -f "$wt/artifacts/$slug.html" ]; then
  verdict="$(python3 -I -c 'import json, sys
sha, record, branch = sys.argv[1:4]
rec = json.loads(record)
if not isinstance(rec, dict) or rec.get("branch") != branch:
    print("unrecorded")
elif rec.get("sha256") == sha:
    print("same")
else:
    print("stale " + "".join(c for c in str(rec.get("date", "")) if c.isprintable())[:32])' "$(blob_sha "artifacts/$slug.html")" "$record" "$branch")"
  case "$verdict" in
    unrecorded) echo "artifact-publish: note: $branch already holds artifacts/$slug.html and this project has no record of publishing it; it is replaced, and recorded once pushed" ;;
    stale*) when="${verdict#stale }"
      if [ "$force" = 1 ]; then
        echo "artifact-publish: --force: replacing artifacts/$slug.html on $branch, which is not what this project last published ($when)"
      else
        echo "artifact-publish: refused: artifacts/$slug.html on $branch is not what this project last published ($when); another publish changed it. Nothing was committed or pushed; --force replaces it." >&2
        exit 4
      fi ;;
  esac
fi

mkdir -p "$wt/artifacts"
cp "$src" "$wt/artifacts/$name.html"
title_of() { tr '\n' ' ' < "$1" | sed -n 's/.*<title>\([^<]*\)<\/title>.*/\1/p' | head -1; }
{
  printf '<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>artifacts</title>'
  printf '<style>body{font:16px/1.5 system-ui,sans-serif;max-width:48rem;margin:40px auto;padding:0 20px;color:#1d1d1b;background:#fbfbf9}li{margin:.35em 0}</style></head><body><h1>artifacts</h1><ul>'
  for f in "$wt"/artifacts/*.html; do
    [ -f "$f" ] && [ ! -L "$f" ] || continue
    n="$(basename "$f")"; t="$(title_of "$f")"; [ -n "$t" ] || t="$n"
    printf '<li><a href="artifacts/%s">%s</a></li>' "$n" "$t"
  done
  printf '</ul></body></html>\n'
} > "$wt/index.html"
touch "$wt/.nojekyll"

git -C "$wt" add -A
if git -C "$wt" diff --cached --quiet; then
  echo "artifact-publish: $name.html is already on $branch — nothing to commit"
else
  git -C "$wt" -c user.name="$(git -C "$root" config user.name || echo design-kit)" \
                -c user.email="$(git -C "$root" config user.email || echo design-kit@localhost)" \
                commit --quiet -m "artifact: $name" -m "Published by design-kit to the $branch pages branch."
  echo "artifact-publish: committed artifacts/$name.html on $branch (local, in a scratch worktree)"
fi
if [ -n "$record" ]; then sent="$(blob_sha "artifacts/$name.html")"; fi

url="$(git -C "$root" remote get-url "$remote")"
pages=""
case "$url" in
  *github.com[:/]*) ownerrepo="${url#*github.com}"; ownerrepo="${ownerrepo#[:/]}"; ownerrepo="${ownerrepo%.git}"
    pages="https://${ownerrepo%%/*}.github.io/${ownerrepo#*/}/artifacts/$name.html" ;;
  *gitlab.com[:/]*) ownerrepo="${url#*gitlab.com}"; ownerrepo="${ownerrepo#[:/]}"; ownerrepo="${ownerrepo%.git}"
    pages="https://${ownerrepo%%/*}.gitlab.io/${ownerrepo#*/}/artifacts/$name.html" ;;
esac

if [ "$push" = 1 ]; then
  git -C "$wt" push --quiet "$remote" "HEAD:refs/heads/$branch"
  echo "artifact-publish: pushed $branch to $remote"
  if [ -n "$record" ]; then
    python3 -I "$here/versions.py" record-publish "$ledger_dir" "$slug" "$sent" "$branch" \
      || echo "artifact-publish: WARN: pushed, but the publish record of $slug was not written; its next publish is refused as stale until --force" >&2
  fi
  if [ -n "$pages" ]; then
    echo "artifact-publish: expected URL once Pages serves branch '$branch' (this script never enables Pages): $pages"
  else
    echo "artifact-publish: remote host not recognised — serve branch '$branch' with whatever static hosting the remote offers"
  fi
else
  echo "artifact-publish: not pushed. Re-run with --push after the user confirms; the branch is '$branch' on '$remote'."
  if [ -n "$pages" ]; then
    echo "artifact-publish: it would serve at $pages once Pages is enabled for that branch"
  fi
fi
