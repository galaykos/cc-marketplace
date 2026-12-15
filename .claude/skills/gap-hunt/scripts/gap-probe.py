#!/usr/bin/env python3
# gap-probe.py: runs a plugin's REGISTERED command hooks (through its hooks.json matchers) or a shipped script on one input per probe,
#   in a throwaway repo and HOME, and says per id whether the gap is open or closed. Refuses an id with no control that fires.
# Misses: mod modules (*.ts), prompt and agent hooks, skill prose, and whether a probe's input is one a real user would produce.
"""Usage: gap-probe.py FILE.jsonl... [--expect open|closed] [--ids G01,G02] [--root DIR] [-v] | --self-test

Exit 0: every id is in the expected state (no --expect: every id is valid, the states are printed).
Exit 1: an id is in the other state. Exit 2: an id proves nothing (no control, a silent control, a benign input that
draws a verdict while the gap is open, a hook that timed out, a bad probe line).
Probe fields: .claude/skills/gap-hunt/references/probe-format.md
"""
import argparse, json, os, re, shutil, subprocess, sys, tempfile
from datetime import datetime, timedelta, timezone

RANK = ["silent", "warn", "rewrite", "ask", "deny"]
ROLES = ("gap", "control", "benign")


def matches(matcher, value):
    if matcher in (None, "", "*"):
        return True
    if re.fullmatch(r"[A-Za-z0-9_|,\- ]+", matcher):
        return value in [m.strip() for m in re.split(r"[|,]", matcher)]
    return re.search(matcher, value) is not None


def selects(matcher, event, subject, payload):
    """Returns the tool name the hook is given, or None when the host would not run it."""
    if matches(matcher, subject):
        return subject
    # Host rule (hooks.md, "Match Monitor commands", CLI 2.1.314+): a Bash matcher also gets a Monitor command, as a Bash call.
    if subject == "Monitor" and event in ("PreToolUse", "PermissionRequest") and payload.get("tool_input", {}).get("command"):
        return "Bash" if matches(matcher, "Bash") else None
    return None


def verdict(event, code, out, err):
    """The strongest effect one hook run has, in the host's terms."""
    if code == 2:
        return "deny", err.strip()
    text = out.strip()
    if not text:
        return "silent", ""
    try:
        data = json.loads(text)
    except ValueError:
        # Plain stdout reaches the model on these two events only.
        return ("warn" if event in ("UserPromptSubmit", "SessionStart") else "silent"), text
    if not isinstance(data, dict):
        return "silent", text
    spec = data.get("hookSpecificOutput") or {}
    choice = spec.get("permissionDecision")
    why = " ".join(str(v) for v in (spec.get("permissionDecisionReason"), data.get("reason"),
                                    spec.get("additionalContext"), data.get("systemMessage")) if v)
    if choice == "deny" or data.get("decision") == "block" or data.get("continue") is False:
        return "deny", why
    if choice == "ask":
        return "ask", why
    changed = [spec[k] for k in ("updatedInput", "updatedToolOutput", "updatedMCPToolOutput") if k in spec]
    if changed:
        return "rewrite", json.dumps(changed)
    return ("warn" if why else "silent"), why


def run(cmd, cwd, env, stdin, limit):
    try:
        p = subprocess.run(["/bin/bash", "-c", cmd], cwd=cwd, env=env, input=stdin, text=True, errors="replace",
                           capture_output=True, timeout=limit)
        return p.returncode, p.stdout, p.stderr
    except subprocess.TimeoutExpired:
        return None, "", "timed out after %ss" % limit


def fill(value, names):
    if isinstance(value, str):
        for key, real in names.items():
            value = value.replace("{%s}" % key, real)
        return re.sub(r"\{ago:(\d+)\}", lambda m: (datetime.now(timezone.utc) - timedelta(seconds=int(m.group(1)))).strftime(
            "%Y-%m-%dT%H:%M:%S.000Z"), value)
    if isinstance(value, list):
        return [fill(v, names) for v in value]
    if isinstance(value, dict):
        return {k: fill(v, names) for k, v in value.items()}
    return value


def probe(p, root):
    """Returns (got, detail, error)."""
    plugin_dir = os.path.join(root, "plugins", p["plugin"])
    if not os.path.isdir(plugin_dir):
        return None, "", "no plugin directory %s" % plugin_dir
    # Not under the temp root: several guards treat a path there as scratch, and a user's repository is not there.
    cache = os.path.expanduser("~/.cache")
    os.makedirs(cache, exist_ok=True)
    work = tempfile.mkdtemp(prefix="gap-probe-", dir=cache)
    tmp = tempfile.mkdtemp(prefix="gap-probe-tmp-")
    try:
        repo, home = (os.path.join(work, d) for d in ("repo", "home"))
        for d in (repo, home):
            os.mkdir(d)
        # {+} expands to nothing: it splits a synthetic credential so the probe file itself holds no credential shape.
        names = {"repo": repo, "home": home, "tmp": tmp, "plugin": plugin_dir, "+": ""}
        p = fill(p, names)
        env = {"PATH": os.environ["PATH"], "HOME": home, "TMPDIR": tmp, "LANG": "C.UTF-8",
               "CLAUDE_PLUGIN_ROOT": plugin_dir, "CLAUDE_PROJECT_DIR": repo, "GIT_CONFIG_GLOBAL": os.path.join(home, ".gitconfig"),
               "GIT_CONFIG_NOSYSTEM": "1"}
        env.update(p.get("env", {}))
        setup = ("git init -q -b main . && git config --global user.email t@example.com && git config --global user.name t\n"
                 + p.get("setup", "") + "\ntrue")
        code, _, err = run("set -e\n" + setup, repo, env, "", 60)
        if code != 0:
            return None, "", "setup failed: %s" % err.strip()[-400:]

        if "run" in p:
            code, out, err = run(p["run"], repo, env, p.get("stdin", ""), p.get("timeout", 60))
            if code is None or code in (126, 127):
                return None, "", err.strip() or "exit %s: the command did not start" % code
            return {"exit": code, "text": out + err}, (out + err).strip(), None

        transcript = os.path.join(work, "transcript.jsonl")
        with open(transcript, "w") as f:
            for line in p.get("transcript", []):
                f.write(json.dumps(line) + "\n")
        event = p["event"]
        payload = {"session_id": "gap-probe", "transcript_path": transcript, "cwd": repo, "permission_mode": "default",
                   "hook_event_name": event}
        if "tool" in p:
            payload.update(tool_name=p["tool"], tool_input=p.get("input", {}), tool_use_id="toolu_probe")
        payload.update(p.get("payload", {}))
        if event == "PostToolUse" and p.get("tool") == "Write":
            written = os.path.join(repo, p["input"]["file_path"])
            os.makedirs(os.path.dirname(written), exist_ok=True)
            with open(written, "w") as f:
                f.write(p["input"].get("content", ""))
        subject = p.get("tool") or payload.get("source") or payload.get("agent_type") or ""
        with open(os.path.join(plugin_dir, "hooks", "hooks.json")) as f:
            groups = json.load(f).get("hooks", {}).get(event, [])
        best, why, ran = "silent", "", 0
        for group in groups:
            given = selects(group.get("matcher"), event, subject, payload)
            if given is None:
                continue
            sent = dict(payload, tool_name=given) if "tool" in p else payload
            for hook in group.get("hooks", []):
                if hook.get("type") != "command":
                    continue
                ran += 1
                code, out, err = run(hook["command"], repo, env, json.dumps(sent), hook.get("timeout", 60))
                if code is None:
                    return None, "", "%s: %s" % (hook["command"], err)
                got, text = verdict(event, code, out, err)
                if RANK.index(got) > RANK.index(best):
                    best, why = got, text
        return best, why or ("no hook registered for %s %s" % (event, subject) if not ran else ""), None
    finally:
        shutil.rmtree(work, ignore_errors=True)
        shutil.rmtree(tmp, ignore_errors=True)


def meets(p, got, detail):
    """Does the result satisfy the probe's want?"""
    want = p["want"]
    if isinstance(want, dict):
        if "exit" in want:
            exits = want["exit"] if isinstance(want["exit"], list) else [want["exit"]]
            if not isinstance(got, dict) or got["exit"] not in exits:
                return False
        text = got["text"] if isinstance(got, dict) else detail
        if "match" in want and not re.search(want["match"], text):
            return False
        if "absent" in want and re.search(want["absent"], text):
            return False
        return "verdict" not in want or got in want["verdict"].split("|")
    return got in want.split("|")


def check_line(p):
    for key in ("id", "role", "plugin", "want"):
        if key not in p:
            return "no %s" % key
    if p["role"] not in ROLES:
        return "role %r is not one of %s" % (p["role"], ", ".join(ROLES))
    if ("run" in p) == ("event" in p):
        return "needs exactly one of run, event"
    if "event" in p and not isinstance(p["want"], dict) and set(p["want"].split("|")) - set(RANK):
        return "want %r is not made of %s" % (p["want"], ", ".join(RANK))
    if "run" in p and not (isinstance(p["want"], dict) and set(p["want"]) & {"exit", "match", "absent"}):
        return "a run probe's want needs exit, match or absent"
    return None


def self_test():
    """Builds a one-hook plugin and checks every state, and both host matcher rules, against it."""
    root = tempfile.mkdtemp(prefix="gap-probe-self-")
    try:
        hooks = os.path.join(root, "plugins", "demo", "hooks")
        os.makedirs(hooks)
        with open(os.path.join(hooks, "h.sh"), "w") as f:
            f.write("""#!/bin/bash
in=$(cat)
case "$in" in
  *'"tool_name": "Bash"'*boom*) printf '{"hookSpecificOutput":{"permissionDecision":"deny"}}' ;;
  *noisy*) printf '{"systemMessage":"x"}' ;;
esac
""")
        os.chmod(os.path.join(hooks, "h.sh"), 0o755)
        with open(os.path.join(hooks, "hooks.json"), "w") as f:
            json.dump({"hooks": {"PreToolUse": [{"matcher": "Bash|.*run_command", "hooks": [
                {"type": "command", "command": '"${CLAUDE_PLUGIN_ROOT}/hooks/h.sh"', "timeout": 5}]}]}}, f)
        line = lambda i, role, cmd, want, tool="Bash": {"id": i, "role": role, "plugin": "demo", "event": "PreToolUse",
                                                        "tool": tool, "input": {"command": cmd}, "want": want}
        fires = lambda i: line(i, "control", "boom", "deny")
        cases = [
            ("CLOSED", [line("a", "gap", "boom", "deny"), fires("a"), line("a", "benign", "ls", "silent")]),
            ("OPEN", [line("b", "gap", "ls", "deny"), fires("b")]),
            ("OPEN", [line("c", "gap", "boom", "deny"), fires("c"), line("c", "benign", "noisy", "silent")]),
            ("INVALID", [line("d", "gap", "ls", "deny")]),
            ("INVALID", [line("e", "gap", "ls", "deny"), line("e", "control", "ls", "deny")]),
            ("INVALID", [line("f", "gap", "ls", "deny"), fires("f"), line("f", "benign", "noisy", "silent")]),
            ("CLOSED", [line("g", "gap", "boom", "deny", "Monitor"), fires("g")]),
            ("OPEN", [line("h", "gap", "boom", "deny", "BashOutputs_x"), line("h", "control", "noisy", "warn", "BashOutputs_x")]),
            ("INVALID", [{"id": "i", "role": "gap", "plugin": "demo", "run": "no-such-command", "want": {"exit": 0}},
                         {"id": "i", "role": "control", "plugin": "demo", "run": "true", "want": {"exit": 0}}]),
        ]
        wrong = 0
        for want, lines in cases:
            path = os.path.join(root, "t.jsonl")
            with open(path, "w") as f:
                f.write("\n".join(json.dumps(x) for x in lines))
            out = subprocess.run([sys.executable, os.path.abspath(__file__), path, "--root", root], capture_output=True, text=True).stdout
            if not out.startswith(want):
                wrong += 1
                print("FAIL  want %s, got: %s" % (want, out.strip()))
        print("self-test: %d of %d cases pass" % (len(cases) - wrong, len(cases)))
        return 1 if wrong else 0
    finally:
        shutil.rmtree(root, ignore_errors=True)


def main():
    if sys.argv[1:] == ["--self-test"]:
        return self_test()
    here = os.path.dirname(os.path.abspath(__file__))
    ap = argparse.ArgumentParser(description="Run gap probes against the shipped plugins.")
    ap.add_argument("files", nargs="+")
    ap.add_argument("--expect", choices=("open", "closed"))
    ap.add_argument("--ids", default="")
    ap.add_argument("--root", default=os.path.abspath(os.path.join(here, "..", "..", "..", "..")))
    ap.add_argument("-v", action="store_true", dest="verbose")
    a = ap.parse_args()

    groups, broken = {}, False
    for path in a.files:
        with open(path) as f:
            for n, line in enumerate(f, 1):
                if not line.strip():
                    continue
                try:
                    p = json.loads(line)
                    why = check_line(p) if isinstance(p, dict) else "not an object"
                except ValueError as e:
                    p, why = None, str(e)
                if why:
                    print("INVALID  %s:%d  %s" % (path, n, why))
                    broken = True
                    continue
                groups.setdefault(p["id"], []).append(p)
    wanted = [i for i in a.ids.split(",") if i]
    for i in wanted:
        if i not in groups:
            print("INVALID  %s  no probe has this id" % i)
            broken = True
    ids = [i for i in groups if not wanted or i in wanted]
    if not ids:
        print("INVALID  no probe ran")
        return 2

    tally = {"OPEN": 0, "CLOSED": 0, "INVALID": 0}
    for i in ids:
        bad, gaps, noisy, lines = [], [], [], []
        for p in groups[i]:
            got, detail, error = probe(p, a.root)
            ok = error is None and meets(p, got, detail)
            shown = "exit %s" % got["exit"] if isinstance(got, dict) else got
            lines.append("    %-7s %-8s want %s  %s%s" % (p["role"], shown, json.dumps(p["want"]), p.get("note", ""),
                                                        ("\n            " + (error or detail)[:300].replace("\n", " ")) if (a.verbose or error) else ""))
            if error:
                bad.append(error)
            elif p["role"] == "gap":
                gaps.append(ok)
            elif p["role"] == "control" and not ok:
                bad.append("a control did not behave as wanted")
            elif p["role"] == "benign" and not ok:
                noisy.append(p.get("note", "benign input"))
        roles = {p["role"] for p in groups[i]}
        for need in ("gap", "control"):
            if need not in roles:
                bad.append("no %s probe" % need)
        if gaps and all(gaps) and noisy:
            state, note = "OPEN", "covered, but a benign input now draws a verdict: " + "; ".join(noisy)
        elif noisy:
            state, note = "INVALID", "a benign input draws a verdict: " + "; ".join(noisy)
        else:
            state = "CLOSED" if gaps and all(gaps) else "OPEN"
            note = "" if state == "CLOSED" else "%d of %d gap inputs open" % (len(gaps) - sum(gaps), len(gaps))
        if bad:
            state, note = "INVALID", "; ".join(dict.fromkeys(bad))
        tally[state] += 1
        print("%-8s %s  %s  %s" % (state, i, groups[i][0]["plugin"], note))
        if a.verbose or state == "INVALID" or (a.expect and state.lower() != a.expect):
            print("\n".join(lines))
    print("%d open, %d closed, %d invalid" % (tally["OPEN"], tally["CLOSED"], tally["INVALID"]))
    if broken or tally["INVALID"]:
        return 2
    other = {"open": "CLOSED", "closed": "OPEN"}.get(a.expect)
    return 1 if other and tally[other] else 0


if __name__ == "__main__":
    sys.exit(main())
