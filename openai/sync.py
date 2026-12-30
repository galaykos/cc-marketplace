#!/usr/bin/env python3
"""Check reviewed Claude inputs and compare a clean Codex build to the Git release."""
import argparse
from collections import defaultdict
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile

import build

ROOT = build.ROOT
REVIEWS = build.HERE / "impact.json"
INPUTS = ("plugins", ".claude-plugin", ".claude", "CLAUDE.md", "templates", "scripts",
          "tests", "rationale", "skills-lock.json", "LICENSE")
DECISIONS = ("shared", "adapted", "claude-only")


def git(*args, cwd=None, env=None):
    return subprocess.check_output(["git", *args], cwd=cwd or ROOT, env=env).decode().rstrip("\n")


def fingerprints():
    """Hash staged object IDs, modes and paths. Deletions and renames count too."""
    groups = defaultdict(hashlib.sha256)
    for record in git("ls-files", "--stage", "-z", "--", *INPUTS).split("\0"):
        if not record:
            continue
        entry, path = record.split("\t", 1)
        if not entry.endswith(" 0"):
            raise ValueError(f"unmerged input {path}")
        parts = path.split("/")
        group = parts[1] if parts[0] == "plugins" and len(parts) >= 3 else "@shared"
        groups[group].update((record + "\0").encode())
    return {key: digest.hexdigest() for key, digest in groups.items()}


def record(reviews, current, group, decision, reason):
    if group not in current and group not in reviews:
        raise ValueError(f"unknown input group {group}")
    if decision not in DECISIONS or not reason.strip():
        raise ValueError("provide an impact decision and reason")
    reviews[group] = dict(digest=current.get(group, "removed"), decision=decision, reason=reason.strip())


def check_reviews(reviews, current):
    pending = []
    for group in sorted(set(reviews) | set(current)):
        review = reviews.get(group, {})
        if (review.get("digest") != current.get(group, "removed")
                or review.get("decision") not in DECISIONS or not review.get("reason", "").strip()):
            pending.append(group)
    if pending:
        raise ValueError("Codex impact review required for " + ", ".join(pending)
                         + ". Review the diff, then run python3 openai/sync.py record GROUP "
                           "{shared,adapted,claude-only} 'reason' and stage openai/impact.json.")


def tree(ref, **kwargs):
    result = {}
    for entry in git("ls-tree", "-rz", ref, **kwargs).split("\0"):
        if entry:
            header, path = entry.split("\t", 1)
            result[path] = header
    return result


def version(value):
    if not re.fullmatch(r"(0|[1-9]\d*)\.(0|[1-9]\d*)\.(0|[1-9]\d*)", value):
        raise ValueError(f"expected a numeric release version, got {value!r}")
    return tuple(map(int, value.split(".")))


def compare(old, new, before, after):
    """Compare all files, including removed helpers, mode-only changes and hook definitions."""
    changed = {p for p in old.keys() | new.keys() if old.get(p) != new.get(p)}
    affected = {p.split("/")[1] for p in changed if p.startswith("plugins/")}
    for name in sorted(affected & before.keys() & after.keys()):
        if version(after[name]) <= version(before[name]):
            raise ValueError(f"{name} changed without a version increase from {before[name]}. "
                             "Bump VERSION in openai/build.py.")
    return changed


def candidate(out, release, prepare):
    # Check in a disposable object store. Only prepare writes candidate objects to this
    # repository. Neither command modifies a ref, the checkout or the user's Git index.
    root = out.parent
    if prepare:
        gitdir = git("rev-parse", "--absolute-git-dir")
    else:
        gitdir = str(root / "objects.git")
        git("init", "--bare", "-q", gitdir)
    env = dict(os.environ, GIT_DIR=gitdir, GIT_WORK_TREE=str(out), GIT_INDEX_FILE=str(root / "index"))
    git("-c", "core.autocrlf=false", "-c", "core.filemode=true", "add", "-f", "--", ".",
        cwd=out, env=env)
    revision = git("write-tree", cwd=out, env=env)
    old, new = tree(release), tree(revision, cwd=out, env=env)
    before = {p.split("/")[1]: json.loads(git("show", f"{release}:{p}"))["version"]
              for p in old if re.fullmatch(r"plugins/[^/]+/plugin\.json", p)}
    after = {p.parent.name: json.loads(p.read_text())["version"]
             for p in (out / "plugins").glob("*/plugin.json")}
    changed = compare(old, new, before, after)
    print(f"{len(changed)} changed files against {release}.")
    for label, names in [("New", after.keys() - before.keys()), ("Retired", before.keys() - after.keys())]:
        if names:
            print(label, ", ".join(sorted(names)))
    for path in sorted(changed):
        print("+" if path not in old else "-" if path not in new else "M", path)
    return revision if changed else None


def prepare_commit(revision, release):
    """Append to one review branch per published base. Never force-push or publish."""
    branch = f"codex/prepare-cc-openai-{release[:12]}"
    ref = f"refs/remotes/origin/{branch}"
    parent = git("rev-parse", "--verify", ref) if git("branch", "-r", "--list", f"origin/{branch}") else release
    if git("merge-base", release, parent) != release:
        raise ValueError("unexpected review branch history")
    source = git("rev-parse", "HEAD")
    if git("rev-parse", parent + "^{tree}") == revision and source in git("log", "-1", "--format=%B", parent):
        commit = parent
    else:
        message = (f"Prepare cc-openai {build.VERSION} for review\n\n"
                   f"Source-Commit: {source}\nRelease-Base: {release}")
        commit = git("commit-tree", revision, "-p", parent, "-m", message)
    print(f"Prepared {commit} for {branch} from {source}")
    return {"branch": branch, "commit": commit, "source": source, "base": release}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="action", required=True)
    note = commands.add_parser("record", help="record a decision for the staged Claude files")
    note.add_argument("group")
    note.add_argument("decision", choices=DECISIONS)
    note.add_argument("reason")
    for name in ("check", "prepare"):
        commands.add_parser(name).add_argument("--release", default="origin/codex/cc-openai")
    args = parser.parse_args()
    reviews = json.loads(REVIEWS.read_text())
    current = fingerprints()
    if git("diff", "--name-only", "--", *INPUTS):
        raise ValueError("stage the intended Claude input changes before recording or checking")
    if args.action == "record":
        record(reviews, current, args.group, args.decision, args.reason)
        REVIEWS.write_text(json.dumps(reviews, indent=2, sort_keys=True) + "\n")
        return
    check_reviews(reviews, current)
    prepare = args.action == "prepare"
    if prepare and git("status", "--porcelain", "--untracked-files=normal"):
        raise ValueError("prepare needs a clean committed source checkout")
    release = git("rev-parse", "--verify", args.release + "^{commit}")
    with tempfile.TemporaryDirectory() as scratch:
        out = Path(scratch) / "market"
        build.build(out, archives=False)
        revision = candidate(out, release, prepare)
    if prepare and revision:
        output = prepare_commit(revision, release)
        if os.environ.get("GITHUB_OUTPUT"):
            with open(os.environ["GITHUB_OUTPUT"], "a") as stream:
                for key, value in output.items():
                    print(f"{key}={value}", file=stream)


if __name__ == "__main__":
    try:
        main()
    except (ValueError, KeyError, OSError, subprocess.CalledProcessError) as error:
        sys.exit(f"Marketplace review failed: {error}")
