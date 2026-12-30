#!/usr/bin/env python3
"""Reject obvious URL reuse. Independent reporting still needs human or model review."""
import re
import sys
from urllib.parse import urlsplit


def urls(text):
    for match in re.findall(r"https?://[^\s<>\"]+", text, re.I):
        url = urlsplit(match.rstrip(".,;)]>"))
        if url.hostname:
            yield url.hostname, url.path.rstrip("/"), url.query


def check(text):
    for number, block in enumerate(re.split(r"(?m)^CLAIM:", text)[1:], 1):
        fields = {}
        for key, value in re.findall(r"(?ms)^([A-Z_]+):(.*?)(?=^[A-Z_]+:|\Z)", block):
            if key in fields and key in ("VERDICT", "FETCH", "CORROBORATION"):
                raise ValueError(f"block {number} has duplicate {key}")
            fields[key] = value.strip()
        if fields.get("VERDICT") != "confirmed":
            continue
        primary = set(urls(fields.get("FETCH", "")))
        secondary = set(urls(fields.get("CORROBORATION", "")))
        if not primary or not secondary - primary:
            raise ValueError(f"block {number} needs a primary URL and a distinct corroborating URL")


if __name__ == "__main__":
    try:
        check(sys.stdin.read())
    except ValueError as error:
        sys.exit(f"verdict-lint: {error}")
