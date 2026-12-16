#!/usr/bin/env python3
# Checks dependency readiness, local branch tips and proof file hashes. Cannot judge test relevance.
from graphlib import TopologicalSorter
import hashlib
import json
from pathlib import Path
import subprocess
import sys


def verify(item, root):
    ref = "refs/heads/" + item["branch"]
    tip = subprocess.run(["git", "show-ref", "--hash", "--verify", ref],
                         capture_output=True, text=True, check=False)
    if tip.returncode:
        raise ValueError(f"missing local branch {item['branch']}")
    if tip.stdout.strip() != item.get("revision"):
        raise ValueError("stale revision")
    evidence = item.get("evidence")
    if not isinstance(evidence, dict) or not evidence:
        raise ValueError("missing proof")
    for name, digest in evidence.items():
        path = Path(name).resolve()
        if Path(name).is_absolute() or not path.is_relative_to(root) or not path.is_file():
            raise ValueError(f"invalid evidence path: {name}")
        h = hashlib.sha256()
        with path.open("rb") as proof:
            for block in iter(lambda: proof.read(65536), b""):
                h.update(block)
        if h.hexdigest() != digest:
            raise ValueError(f"evidence changed: {name}")


def check(plan):
    if not plan["goal"].strip() or not plan["milestones"]:
        raise ValueError("expected a goal and milestones")
    graph = {}
    for item in plan["milestones"]:
        key = item["id"]
        deps = item["depends"]
        if not key.strip() or key in graph or not isinstance(deps, list):
            raise ValueError(f"invalid or duplicate milestone: {key}")
        if not item["acceptance"].strip() or not item["branch"].strip():
            raise ValueError(f"{key}: missing branch or acceptance")
        if item["status"] not in ("queued", "active", "blocked", "done"):
            raise ValueError(f"{key}: unknown state")
        if len(set(deps)) != len(deps) or any(not isinstance(dep, str) for dep in deps):
            raise ValueError(f"{key}: invalid prerequisites")
        graph[key] = deps

    # Reject an invalid graph before printing any actionable status.
    order = list(TopologicalSorter(graph).static_order())
    items = {item["id"]: item for item in plan["milestones"]}
    owners = {}
    errors = {}
    root = Path.cwd().resolve()
    for key in order:
        if key not in items:
            raise ValueError(f"missing prerequisite: {key}")
        item = items[key]
        if item["status"] != "done":
            continue
        try:
            verify(item, root)
            for name in item["evidence"]:
                owner = owners.setdefault(Path(name).resolve(), key)
                if owner != key:
                    errors[key] = errors[owner] = f"shared evidence: {name}"
        except (ValueError, OSError, RuntimeError) as error:
            errors[key] = str(error)

    states = {}
    for key in order:
        state = items[key]["status"]
        missing = [dep for dep in graph[key] if states[dep] != "done"]
        if missing and state in ("active", "done"):
            errors.setdefault(key, "unfinished prerequisites: " + ", ".join(missing))
        if key in errors:
            state = "review"
        elif state == "queued":
            state = "waiting" if missing else "ready"
        states[key] = state

    for key, item in items.items():
        print(key, states[key], item["acceptance"], sep="\t")
    if errors:
        raise ValueError("\n".join(f"{key}: {message}" for key, message in errors.items()))


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit("Usage: roadmap.py roadmap.json")
    try:
        check(json.loads(Path(sys.argv[1]).read_text(encoding="utf-8")))
    except (AttributeError, KeyError, TypeError, ValueError, OSError, RuntimeError) as error:
        sys.exit(f"Roadmap needs review: {error}")
