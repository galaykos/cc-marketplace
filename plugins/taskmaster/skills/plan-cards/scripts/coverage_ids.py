#!/usr/bin/env python3
# Cross-check spec IDs, index coverage and card proof references. Meaning still requires review.
from collections import defaultdict
from pathlib import Path
import re
import sys


def lines(path):
    fence = None
    for line in path.read_text(encoding="utf-8").splitlines():
        mark = re.match(r"^ {0,3}(`{3,}|~{3,})", line)
        if fence:
            if mark and mark[1].startswith(fence) and not line[mark.end():].strip():
                fence = None
        elif mark:
            fence = mark[1]
        else:
            yield line


def criteria(path, heading):
    active = False
    result = {}
    for line in lines(path):
        if re.match(r"^#{1,2}\s", line):
            active = line.rstrip() == heading
        elif active and line.strip():
            criterion = line.strip()
            cards = set()
            if heading == "## Coverage":
                if not line.startswith("|"):
                    continue
                cells = [cell.strip() for cell in line.strip().strip("|").split("|")]
                if cells[0].casefold() == "success criterion" or re.fullmatch(r":?-+:?", cells[0]):
                    continue
                if len(cells) != 2 or not re.fullmatch(r"\d+(?:\s*,\s*\d+)*", cells[1]):
                    sys.exit(f"{path}: expected a criterion and comma-separated card numbers: {line}")
                criterion = cells[0]
                cards = {int(card) for card in cells[1].split(",")}
            match = re.match(r"(?:[-*]\s+)?[*`_]*C([1-9]\d*)[*`_]*(?:[.:]\s*|\s+|$)", criterion)
            if not match:
                sys.exit(f"{path}: expected a numbered criterion under {heading}: {line}")
            key = int(match[1])
            if key in result:
                sys.exit(f"{path}: duplicate ID C{key}")
            result[key] = cards
    if not result:
        sys.exit(f"{path}: expected numbered criteria under {heading}")
    return result


def proof_map(directory):
    refs = defaultdict(set)
    for path in directory.glob("[0-9]*-*.md"):
        number = path.name.split("-", 1)[0]
        if not number.isdigit():
            continue
        proof = False
        for line in lines(path):
            if line.strip() == "<proof>":
                proof = True
            elif line.strip() == "</proof>":
                proof = False
            elif proof and (match := re.match(r'\s*<criterion\s+ref="C(\d+)"', line)):
                refs[int(match[1])].add(int(number))
    return refs


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit("Usage: coverage_ids.py spec.md 00-INDEX.md")
    spec_path, index_path = map(Path, sys.argv[1:])
    try:
        spec = criteria(spec_path, "## Success criteria")
        index = criteria(index_path, "## Coverage")
        proofs = proof_map(index_path.parent)
    except (OSError, UnicodeError) as error:
        sys.exit(str(error))
    for label, difference in (("Missing", spec.keys() - index.keys()), ("Unknown", index.keys() - spec.keys())):
        if difference:
            print(f"{label} coverage IDs: " + ", ".join(f"C{i}" for i in sorted(difference)))
    for key in sorted(index.keys() | proofs.keys()):
        if index.get(key) != proofs.get(key):
            print(f"C{key}: index cards {sorted(index.get(key, []))}, proof cards {sorted(proofs.get(key, []))}")
    sys.exit(int(spec.keys() != index.keys() or index != proofs))
