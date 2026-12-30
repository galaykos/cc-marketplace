#!/usr/bin/env python3
# Translates Codex shell and patch events for selected checks. Hunk context, renames and deletions are partial.
import json
import os
from pathlib import Path
import re
import subprocess
import sys


def contextual_hunks(lines):
    """Retain unchanged anchors for the workflow guard's on-disk reconstruction."""
    old, new = [], []
    for line in [*lines, "@@"]:
        if line.startswith("@@"):
            if old and old != new:
                yield {"old_string": "\n".join(old), "new_string": "\n".join(new)}
            old, new = [], []
        elif line.startswith((" ", "+", "-")):
            if not line.startswith("+"):
                old.append(line[1:])
            if not line.startswith("-"):
                new.append(line[1:])


def patch_files(patch):
    """Keep old and new text separate. Never scan a removed secret as an insertion."""
    for match in re.finditer(
        r"^\*\*\* (Add|Update) File: ([^\n]+)\n(.*?)(?=^\*\*\* (?:Add|Update|Delete) File: |^\*\*\* End Patch|\Z)",
        patch, re.M | re.S
    ):
        kind, filename, body = match.groups()
        lines = body.split("\n")
        if lines[0].startswith("*** Move to: "):
            filename = lines.pop(0)[len("*** Move to: "):]
        new = "\n".join(line[1:] for line in lines if line.startswith("+"))
        old = "\n".join(line[1:] for line in lines if line.startswith("-"))
        if kind == "Add":
            yield "Write", {"file_path": filename, "content": new}
        else:
            fields = {"file_path": filename, "old_string": old, "new_string": new}
            if ".github/workflows/" in filename:
                fields["patch_hunks"] = list(contextual_hunks(lines))
            yield "Edit", fields


def events(event):
    if event["tool_name"] == "apply_patch":
        for tool, fields in patch_files(event["tool_input"]["command"]):
            yield dict(event, tool_name=tool, tool_input=fields)
    else:
        yield event


def check(event, scripts):
    hook = event["hook_event_name"]
    notes = []
    for payload in events(event):
        for script in scripts:
            result = subprocess.run(
                ["bash", str(script)], input=json.dumps(payload), capture_output=True,
                text=True, check=True, env=dict(os.environ, CLAUDE_PLUGIN_ROOT=str(script.parent.parent))
            )
            if not result.stdout.strip():
                continue
            reply = json.loads(result.stdout)
            data = reply.get("hookSpecificOutput", {})
            decision = data.get("permissionDecision")
            if hook == "PreToolUse" and decision in ("deny", "ask"):
                reason = data["permissionDecisionReason"]
                if decision == "ask":
                    reason = "Review required. This hook cannot open an approval dialog. " + reason
                return {"hookEventName": hook, "permissionDecision": "deny",
                        "permissionDecisionReason": reason}
            note = data.get("additionalContext") or reply.get("systemMessage")
            if note and note not in notes:
                notes.append(note)
    if notes:
        return {"hookEventName": hook, "additionalContext": "\n".join(notes)}


if __name__ == "__main__":
    # The installed definition supplies these paths. Payload text is data, never a shell argument.
    root = Path(__file__).resolve().parents[1]
    result = check(json.load(sys.stdin), [root / path for path in sys.argv[1:]])
    if result:
        print(json.dumps({"hookSpecificOutput": result}))
