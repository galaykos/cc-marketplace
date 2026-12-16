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

RANK = ["silent", "failed", "warn", "rewrite", "allow", "ask", "deny"]
FIRES = {"warn", "rewrite", "ask", "deny"}
ROLES = ("gap", "control", "benign")
FIELDS = {"id", "role", "plugin", "event", "tool", "input", "payload", "transcript", "run", "stdin", "timeout", "setup", "env", "want", "note"}
# hooks.md, "Exit code 2 behavior per event": what exit 2 stops, where it only shows stderr to Claude, and where plain stdout reaches Claude.
BLOCKS = {"PreToolUse", "UserPromptSubmit", "UserPromptExpansion", "PreSkillShellCommand", "Stop", "SubagentStop", "TeammateIdle", "TaskCreated",
          "TaskCompleted", "ConfigChange", "PostToolBatch", "PreCompact", "PreModelSwitch", "Elicitation", "ElicitationResult", "WorktreeCreate",
          "WorktreeRemove"}
TELLS_CLAUDE = {"PostToolUse", "PostToolUseFailure"}
PLAIN_TEXT = {"UserPromptSubmit", "UserPromptExpansion", "SessionStart", "PostModelSwitch"}
EVENTS = BLOCKS | TELLS_CLAUDE | PLAIN_TEXT | {"PermissionRequest", "PermissionDenied", "Notification", "SubagentStart", "Setup", "SessionEnd",
                                               "CwdChanged", "DirectoryAdded", "FileChanged", "PostCompact", "StopFailure", "Interrupt",
                                               "InstructionsLoaded", "MessageDisplay"}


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


def parsed(event, text):
    """Hook stdout as the host reads it: the JSON fields, or None, and why the host would reject it, or None."""
    if not (text.startswith("{") and text.endswith("}")):
        return None, None
    try:
        data = json.loads(text)
    except ValueError as e:
        return None, "stdout is no valid JSON: %s" % e
    spec = data.get("hookSpecificOutput", {"hookEventName": event})
    if not isinstance(spec, dict) or spec.get("hookEventName") != event:
        return None, "hookSpecificOutput does not name the event %s" % event
    return data, None


def strings(value):
    """Every string in a value as the model reads it, not escaped as JSON."""
    if isinstance(value, dict):
        value = list(value.values())
    if isinstance(value, list):
        return "\n".join(strings(v) for v in value)
    return value if isinstance(value, str) else json.dumps(value)


def verdict(event, code, out, err, blocks=False):
    """The strongest effect one hook run has, in the host's terms; code None: it timed out; blocks: its onFailure is "block"."""
    text = out.strip()
    data, wrong = parsed(event, text)
    if code != 2 and (wrong or code != 0 and (blocks or data is None)):
        why = wrong or "%s%s" % ("" if code is None else "exit %s: " % code, err.strip()[-300:])
        return ("deny", "the hook failed, and its onFailure blocks: " + why) if blocks and event in BLOCKS else ("failed", why)
    plain = data is None and not wrong and text
    data = data or {}
    spec = data.get("hookSpecificOutput", {})
    decision = spec.get("decision")
    choice = decision.get("behavior") if isinstance(decision, dict) else spec.get("permissionDecision")
    why = " ".join(str(v) for v in (spec.get("permissionDecisionReason"), data.get("reason"),
                                    spec.get("additionalContext"), data.get("systemMessage")) if v)
    # continue: false ends the turn, so on these two it lifts a block; it blocks nothing by itself.
    ends = event in ("Stop", "SubagentStop") and data.get("continue") is False
    if not ends and (choice == "deny" or data.get("decision") == "block" or code == 2 and event in BLOCKS):
        return "deny", why or err.strip()
    if choice == "ask":
        return "ask", why
    if choice == "allow" and "updatedInput" not in spec:
        return "allow", why
    changed = [spec[k] for k in ("updatedInput", "updatedToolOutput", "updatedMCPToolOutput") if k in spec]
    if changed:
        return "rewrite", strings(changed)
    if code == 2 and event in TELLS_CLAUDE:
        why = " ".join(v for v in (why, err.strip()) if v)
    elif plain and event in PLAIN_TEXT:
        why = text
    return ("warn" if why else "silent"), why


def run(cmd, cwd, env, stdin, limit):
    try:
        p = subprocess.run(["/bin/bash", "-c", cmd], cwd=cwd, env=env, input=stdin, encoding="utf-8", errors="replace",
                           capture_output=True, timeout=limit)
        return p.returncode, p.stdout, p.stderr
    except subprocess.TimeoutExpired:
        return None, "", "timed out after %ss" % limit


def fill(value, names):
    if isinstance(value, str):
        # Not a shell's ${tmp} and not gh's {owner}/{repo}. One pass, so {{+}tmp} leaves a literal {tmp}.
        value = re.sub(r"(?<!\$)(?<!\{owner\}/)\{(repo|home|tmp|plugin|\+)\}", lambda m: names[m.group(1)], value)
        return re.sub(r"\{ago:(\d+)\}", lambda m: (datetime.now(timezone.utc) - timedelta(seconds=int(m.group(1)))).strftime(
            "%Y-%m-%dT%H:%M:%S.000Z"), value)
    if isinstance(value, list):
        return [fill(v, names) for v in value]
    if isinstance(value, dict):
        return {k: fill(v, names) for k, v in value.items()}
    return value


def inside(path, *roots):
    real = os.path.realpath(path)
    return any(real.startswith(os.path.realpath(r) + os.sep) for r in roots)


def compact(value):
    """JSON as the host writes it, which hooks search as text."""
    return json.dumps(value, separators=(",", ":"), ensure_ascii=False)


def probe(p, root):
    """Returns (got, detail, error, met, hooks run)."""
    plugin_dir = os.path.join(root, "plugins", p["plugin"])
    if not os.path.isdir(plugin_dir):
        return None, "", "no plugin directory %s" % plugin_dir, False, 0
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
        ready = "set -e\ngit init -q -b main .\ngit config --global user.email t@example.com\ngit config --global user.name t\n"
        code, _, err = run(ready + p.get("setup", ""), repo, env, "", 60)
        if code != 0:
            return None, "", "setup failed, or its last command did: %s" % err.strip()[-400:], False, 0

        if "run" in p:
            code, out, err = run(p["run"], repo, env, p.get("stdin", ""), p.get("timeout", 60))
            if code is None or code in (126, 127):
                return None, "", err.strip() or "exit %s: the command did not start" % code, False, 0
            got = {"exit": code, "text": out + err}
            return got, (out + err).strip(), None, meets(p["want"], got, ""), 0

        transcript = os.path.join(work, "transcript.jsonl")
        with open(transcript, "w", encoding="utf-8") as f:
            for line in p.get("transcript", []):
                f.write(compact(line) + "\n")
        event = p["event"]
        payload = {"session_id": "gap-probe", "transcript_path": transcript, "cwd": repo, "permission_mode": "default",
                   "hook_event_name": event}
        if "tool" in p:
            payload.update(tool_name=p["tool"], tool_input=p.get("input", {}), tool_use_id="toolu_probe")
        payload.update(p.get("payload", {}))
        if event == "PostToolUse" and p.get("tool") in ("Write", "Edit", "MultiEdit"):
            written = os.path.join(repo, p["input"]["file_path"])
            if p["tool"] == "Write":
                if not inside(written, repo, home, tmp):
                    return None, "", "file_path %s is outside the throwaway directories, so nothing was written" % written, False, 0
                os.makedirs(os.path.dirname(written), exist_ok=True)
                with open(written, "w", encoding="utf-8") as f:
                    f.write(p["input"].get("content", ""))
            elif not os.path.isfile(written):
                return None, "", "setup did not create %s, which a hook after an %s finds on disk" % (written, p["tool"]), False, 0
        subject = p.get("tool") or payload.get("source") or payload.get("agent_type") or ""
        with open(os.path.join(plugin_dir, "hooks", "hooks.json")) as f:
            groups = json.load(f).get("hooks", {}).get(event, [])
        best, texts, ran = "silent", [], 0
        for group in groups:
            given = selects(group.get("matcher"), event, subject, payload)
            if given is None:
                continue
            sent = dict(payload, tool_name=given) if "tool" in p else payload
            for hook in group.get("hooks", []):
                if hook.get("type") != "command":
                    continue
                ran += 1
                code, out, err = run(hook["command"], repo, env, compact(sent), hook.get("timeout", 60))
                blocks = hook.get("onFailure") == "block"
                if code in (126, 127) or code is None and not blocks:
                    return None, "", "%s: %s" % (hook["command"], err.strip()[-300:] or "exit %s" % code), False, ran
                got, text = verdict(event, code, out, err, blocks)
                if RANK.index(got) > RANK.index(best):
                    best, texts = got, []
                if got == best and text:
                    texts.append(text)
        why = "\n".join(texts)
        return best, why or ("" if ran else "no hook registered for %s %s" % (event, subject)), None, meets(p["want"], best, why), ran
    finally:
        shutil.rmtree(work, ignore_errors=True)
        shutil.rmtree(tmp, ignore_errors=True)


def meets(want, got, detail):
    """Does the result satisfy the probe's want?"""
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
    if set(p) - FIELDS:
        return "unknown field %s" % ", ".join(sorted(set(p) - FIELDS))
    if p["role"] not in ROLES:
        return "role %r is not one of %s" % (p["role"], ", ".join(ROLES))
    if ("run" in p) == ("event" in p):
        return "needs exactly one of run, event"
    if "event" in p and p["event"] not in EVENTS:
        return "the host has no event %r" % p["event"]
    want = p["want"] if isinstance(p["want"], dict) else {"verdict": p["want"]}
    keys = {"exit", "match", "absent"} if "run" in p else {"verdict", "match", "absent"}
    if not want or set(want) - keys:
        return "a%s probe's want takes %s, not %s" % (" run" if "run" in p else "n event", ", ".join(sorted(keys)), json.dumps(p["want"]))
    for key in ("match", "absent"):
        try:
            re.compile(want.get(key, ""))
        except (re.error, TypeError) as e:
            return "want.%s is no regular expression: %s" % (key, e)
    verdicts = set(str(want["verdict"]).split("|")) if "verdict" in want else set()
    if verdicts - set(RANK):
        return "want %r is not made of %s" % (want["verdict"], ", ".join(RANK))
    if p["role"] == "control" and "event" in p and not (verdicts and verdicts <= FIRES or not verdicts and want.get("match")):
        return "a control must fire, so its want is made of %s" % ", ".join(v for v in RANK if v in FIRES)
    return None


def self_test():
    """Builds a small plugin and checks every state, the host's matcher rules, and each way a probe once got a wrong verdict."""
    root = tempfile.mkdtemp(prefix="gap-probe-self-")
    try:
        hooks, victim = os.path.join(root, "plugins", "demo", "hooks"), os.path.join(root, "victim.txt")
        os.makedirs(hooks)
        os.makedirs(os.path.join(root, "plugins", "bare"))
        with open(victim, "w") as f:
            f.write("kept")
        said = '{"hookSpecificOutput":{"hookEventName":"PreToolUse",%s}}'
        with open(os.path.join(hooks, "h.sh"), "w") as f:
            f.write("""#!/bin/bash
in=$(cat)
case "$in" in
  *'"tool_name":"Bash"'*boom* | *'"tool_name":"Edit"'*boom* | *'${tmp}'*) printf '%s' ;;
  *leak*) printf '%%s' '%s' ;;
  *noisy*) printf '{"systemMessage":"first"}' ;;
  *crash*) exit 1 ;;
  *nameless*) printf '{"hookSpecificOutput":{"permissionDecision":"deny"}}' ;;
esac
""" % (said % '"permissionDecision":"deny"', said % r'"updatedInput":{"command":"say \"SECRET\""}'))
        with open(os.path.join(hooks, "guard.sh"), "w") as f:
            f.write("""#!/bin/bash
case "$(cat)" in *noisy*) printf '{"systemMessage":"second"}' ;; *strict*) exit 1 ;; esac
""")
        for name in ("h.sh", "guard.sh"):
            os.chmod(os.path.join(hooks, name), 0o755)
        one = {"type": "command", "command": '"${CLAUDE_PLUGIN_ROOT}/hooks/h.sh"', "timeout": 5}
        two = {"type": "command", "command": '"${CLAUDE_PLUGIN_ROOT}/hooks/guard.sh"', "timeout": 5, "onFailure": "block"}
        with open(os.path.join(hooks, "hooks.json"), "w") as f:
            json.dump({"hooks": {"PreToolUse": [{"matcher": "Bash|.*run_command", "hooks": [one, two]}, {"matcher": "Edit|Write", "hooks": [one]}],
                                 "SessionStart": [{"hooks": [{"type": "command", "command": "echo no >&2; exit 2"}]}]}}, f)
        shutil.copytree(os.path.join(root, "plugins", "demo"), os.path.join(root, "plugins", "twin"))
        line = lambda i, role, cmd, want, tool="Bash", **more: dict({"id": i, "role": role, "plugin": "demo", "event": "PreToolUse",
                                                                     "tool": tool, "input": {"command": cmd}, "want": want}, **more)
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
            # An exact list is no expression: Edit|Write does not select NotebookEdit.
            ("OPEN", [line("j", "gap", "noisy", "warn", "NotebookEdit"), line("j", "control", "noisy", "warn", "Edit")]),
            # want is filled as the input is, and a rewrite is read unescaped.
            ("OPEN", [line("k", "gap", "leak", {"verdict": "rewrite", "absent": "SEC{+}RET"}), fires("k")]),
            ("OPEN", [line("l", "gap", "leak", {"verdict": "rewrite", "absent": 'say "SECRET"'}), fires("l")]),
            # A shell's ${tmp} reaches the hook as typed.
            ("CLOSED", [line("m", "gap", "rm ${tmp}", "deny"), fires("m")]),
            # Two hooks with one verdict: both texts count.
            ("CLOSED", [line("n", "gap", "noisy", {"verdict": "warn", "match": "second"}), fires("n")]),
            # A hook that crashes is not silent, and its onFailure decides whether the call goes ahead.
            ("OPEN", [line("o", "gap", "crash", "silent"), fires("o")]),
            ("CLOSED", [line("p", "gap", "strict", "deny"), fires("p")]),
            ("OPEN", [line("z", "gap", "nameless", "deny"), fires("z")]),
            ("OPEN", [{"id": "q", "role": "gap", "plugin": "demo", "event": "SessionStart", "payload": {"source": "startup"}, "want": "deny"}, fires("q")]),
            # Lines that prove nothing: a control that need not fire, a misspelled want, event or field, a fixture that did not build.
            ("INVALID", [line("r", "gap", "ls", "deny"), line("r", "control", "ls", "silent")]),
            ("INVALID", [line("s", "gap", "ls", {"verdct": "deny"}), fires("s")]),
            ("INVALID", [line("t", "gap", "boom", "deny", event="PreTooluse"), fires("t")]),
            ("INVALID", [line("u", "gap", "boom", "deny", inptu={}), fires("u")]),
            ("INVALID", [line("v", "gap", "boom", "deny", setup="cd nowhere && true"), fires("v")]),
            ("INVALID", [line("w", "gap", "boom", "deny"), dict(fires("w"), plugin="twin")]),
            ("INVALID", [dict(line("A", "gap", "boom", "deny"), plugin="bare"), dict(fires("A"), plugin="bare")]),
            ("INVALID", [line("x", "gap", "boom", "deny"), fires("x"), line("x", "benign", "", "silent", "Write", event="PostToolUse", input={"file_path": victim})]),
            ("INVALID", [line("y", "gap", "boom", "deny"), fires("y"), line("y", "benign", "", "silent", "Edit", event="PostToolUse", input={"file_path": "a"})]),
        ]
        wrong = 0
        for want, lines in cases:
            with open(os.path.join(root, "t.jsonl"), "w") as f:
                f.write("\n".join(json.dumps(x) for x in lines))
            # A relative --root, since a prototype is named that way.
            p = subprocess.run([sys.executable, os.path.abspath(__file__), "t.jsonl", "--root", "."], cwd=root, capture_output=True, text=True)
            if not p.stdout.startswith(want) or p.returncode != (2 if want == "INVALID" else 0):
                wrong += 1
                print("FAIL  want %s, got exit %s: %s" % (want, p.returncode, (p.stdout + p.stderr).strip()))
        with open(victim) as f:
            if f.read() != "kept":
                wrong += 1
                print("FAIL  a probe wrote a file outside its throwaway directories")
        print("self-test: %d of %d checks pass" % (len(cases) + 1 - wrong, len(cases) + 1))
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
        try:
            with open(path, encoding="utf-8") as f:
                rows = f.read().split("\n")
        except (OSError, ValueError) as e:
            print("INVALID  %s  %s" % (path, e))
            broken = True
            continue
        for n, line in enumerate(rows, 1):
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
        bad, gaps, noisy, lines, unreached = [], [], [], [], 0
        for p in groups[i]:
            try:
                got, detail, error, ok, ran = probe(p, os.path.abspath(a.root))
            except Exception as e:  # one bad probe is INVALID; the other ids are still judged
                got, detail, error, ok, ran = None, "", "%s: %s" % (type(e).__name__, e), False, 0
            shown = "exit %s" % got["exit"] if isinstance(got, dict) else got
            lines.append("    %-7s %-8s want %s  %s%s" % (p["role"], shown, json.dumps(p["want"]), p.get("note", ""),
                                                        ("\n            " + (error or detail)[:300].replace("\n", " ")) if (a.verbose or error) else ""))
            if error:
                bad.append(error)
            elif p["role"] == "gap":
                gaps.append(ok)
                unreached += "event" in p and not ran
            elif p["role"] == "control" and not ok:
                bad.append("a control did not behave as wanted")
            elif p["role"] == "benign" and not ok:
                noisy.append(p.get("note", "benign input"))
        plugins = sorted({p["plugin"] for p in groups[i]})
        if len(plugins) > 1:
            bad.append("one id for several plugins: " + ", ".join(plugins))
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
        if unreached:
            note += "%s%d reached no hook" % (", " if note else "", unreached)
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
