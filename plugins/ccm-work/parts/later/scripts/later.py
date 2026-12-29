#!/usr/bin/env python3
"""later.py: one list per repository of work put off, .cc-artifacts/later/later.jsonl, shared by its linked worktrees. A row is due when its release (or a later one)
is tagged, its date has come or its PR is merged into HEAD. A row that quotes a comment shows only where that comment is in the checkout, and is dropped 90 days after it was last seen.
Misses: a condition in other words, a bare "2.0" with no v or release word, a release of another product, a tag or merge not fetched yet, a row on another machine, a comment written through Bash.
"""
# Usage:
#   later.py add "<text>" [--when "<condition>"] [--who you|claude] [--from <where>] [--file F --line "<comment as written>"]
#   later.py list [--all]          open rows, due first; --all also those whose comment is not in this checkout, and closed ones
#   later.py done <id> [--why W]   closes a row
#   later.py due [--new]           due rows only; --new: only those not told in the last 7 days, at most 10, and marks them told
#   later.py capture               reads a PostToolUse payload on stdin and adds each new comment that puts work off until a release, a date or a PR
# Exit codes: 0 done (due: rows printed or none), 1 no such row, 2 usage, 3 not a git repository
import datetime, hashlib, json, os, re, subprocess, sys

try:
    import fcntl
except ImportError:  # Windows: two sessions writing at once can lose a row
    fcntl = None

MONTHS = "january february march april may june july august september october november december".split()
MONTH = "(" + "|".join(rf"{m[:3]}(?:{m[3:]})?" if m != "september" else "sept?(?:ember)?" for m in MONTHS) + r")\b\.?"
AFTER = r"\b(?:once|after|when|until|till|as soon as|before)\b"
OURS = r"(?:\s+(?:we|the|our|a|have|has|had|are|is|on|tag(?:ged)?|releas(?:e|ed|ing)|version|ship(?:ped|s)?|cut|publish(?:ed)?|reach(?:ed)?|merged?|merging|land(?:ed)?))*\s+"
OUT = r"(?:\s+(?:is|was|are|has been|gets?))?\s+(?:tagged|released|out|shipped|published|cut|live|ships|lands|release)\b"
RELEASE = re.compile(rf"(?:{AFTER}{OURS}|\bin\s+)v(?P<a>\d+(?:\.\d+){{1,2}}\b(?![-\w.]*\w)|\d+(?=\s*(?:$|[,;:()*!]|\.(?!\d)|\s-)|{OUT}))|{AFTER}(?:{OURS})(?P<b>\d+\.\d+(?:\.\d+)?){OUT}|{AFTER}{OURS}(?<=release |version )(?P<c>\d+(?:\.\d+){{1,2}})\b", re.I)
PULL = re.compile(rf"{AFTER}{OURS}(?:(?:PR|pull request)\s*#?|#)([1-9]\d{{0,4}})\b", re.I)
DATE = re.compile(rf"(?:{AFTER}|\b(?:on|from|by)\b)\s+(?:the\s+|the end of\s+)?(?:(20\d\d)-(\d\d)-(\d\d)\b|(\d{{1,2}})(?:st|nd|rd|th)?(?: of)? {MONTH}(?:,? (20\d\d)\b)?|{MONTH} (\d{{1,2}})(?:st|nd|rd|th)?\b(?:,? (20\d\d)\b)?|{MONTH} (20\d\d)\b)", re.I)
VERB = re.compile(r"\b(?:TODO|FIXME|drop|remove|delete|retire|revert|replace|switch|stop|temporary|temporarily|keep|kept|clean up)\b", re.I)
COMMENT = re.compile(r"^(?:\S.*?\s)?(?://|#|--|/?\*|<!--|\{\{--|\{/\*|;)")
VALUES = {"tag": r"\d+(\.\d+){0,2}", "pr": r"\d+", "date": r"\d{4}-\d\d-\d\d", "none": ""}
LIST = ".cc-artifacts/later/later.jsonl"
TELL_DAYS, KEEP_DAYS, MAX_LINE, MAX_TOLD = 7, 90, 400, 10


def git(root, *args, feed=None):
    r = subprocess.run(["git", "-C", root, *args], input=feed, capture_output=True, encoding="utf-8", errors="replace")
    return r.stdout.strip() if r.returncode == 0 else ""


def home(cwd):
    """The checkout's top folder, and the folder that holds the repository's one list."""
    top, common = git(cwd, "rev-parse", "--show-toplevel"), git(cwd, "rev-parse", "--path-format=absolute", "--git-common-dir")
    if not top:
        return "", ""
    if os.path.basename(common) == ".git":
        return top, os.path.dirname(common)
    return top, common if git(common, "rev-parse", "--is-bare-repository") == "true" else top


def day_of(m, today):
    """The day a DATE match names; a month alone means its end."""
    y, mon, d, d1, m1, y1, m2, d2, y2, m3, y3 = m.groups()
    number = lambda name: [x[:3] for x in MONTHS].index(name[:3].lower()) + 1
    try:
        if (m1 or m2) in ("may", "march") and not (y1 or y2):  # "before 10 may be missing"
            return None
        if y:
            return datetime.date(int(y), int(mon), int(d))
        if m3:
            return datetime.date(int(y3) + number(m3) // 12, number(m3) % 12 + 1, 1)
        month, day, year = (number(m1), int(d1), y1) if m1 else (number(m2), int(d2), y2)
        return datetime.date(int(year) if year else today.year + ((month, day) < (today.month, today.day)), month, day)
    except ValueError:
        return None


def condition(text, today):
    """The release, PR or date the text waits for: first what follows the verb ("deprecated in v2.0, remove in v3.0"), then anywhere."""
    verb = VERB.search(text)
    for part in ([text[verb.start():]] if verb else []) + [text]:
        found = []
        for kind, rx in (("tag", RELEASE), ("pr", PULL), ("date", DATE)):
            m = rx.search(part)
            value = m and (day_of(m, today).isoformat() if kind == "date" and day_of(m, today) else "" if kind == "date" else next(x for x in m.groups() if x))
            if value:
                found.append((m.start(), {"kind": kind, "value": value}))
        if found:
            return min(found, key=lambda x: x[0])[1]
    return {"kind": "none", "value": ""}


def given(when, today):
    """A condition somebody typed as one: "v2.0", "#41" and "2027-01-10" need no "after"."""
    return next((c for c in (condition(f"{lead}{when}", today) for lead in ("", "after ", "after release ")) if c["kind"] != "none"), {"kind": "none", "value": ""})


def versions(root):
    """The release tags, as (numbers, name); tags with a name before the number count only where no plain one exists."""
    plain, named = [], []
    for tag in git(root, "tag", "-l").split("\n"):
        m = re.fullmatch(r"(.*[@/_-])?v?(\d+)\.(\d+)(?:\.(\d+))?", tag)
        if m:
            (named if m.group(1) else plain).append((tuple(int(x or 0) for x in m.groups()[1:]), tag))
    return sorted(plain or named)


def reasons(rows, root, today):
    """{id: why it is due} for the rows that are; one git call per kind, however many rows."""
    out, tags = {}, None
    for r in rows:
        kind, value = r["due"]["kind"], r["due"]["value"]
        if kind == "date" and value <= today.isoformat():
            out[r["id"]] = f"since {value}"
        elif kind == "tag":
            tags = versions(root) if tags is None else tags
            want = tuple(([int(x) for x in value.split(".")] + [0, 0])[:3])
            hit = next((name for numbers, name in tags if numbers >= want), "")
            if hit:
                out[r["id"]] = f"{hit} is tagged"
    pulls = [r for r in rows if r["due"]["kind"] == "pr"]
    if pulls:
        numbers = "|".join(sorted({r["due"]["value"] for r in pulls}))
        log = git(root, "log", "--format=%s", "-E", f"--grep=^Merge pull request #({numbers}) ", f"--grep=\\(#({numbers})\\)$")
        merged = set(re.findall(r"^Merge pull request #(\d+) |\(#(\d+)\)$", log, re.M))
        merged = {x or y for x, y in merged}
        out.update({r["id"]: f"#{r['due']['value']} is merged" for r in pulls if r["due"]["value"] in merged})
    return out


class List:
    """The rows. `with` holds a lock from the read to the write, so no git call belongs inside."""

    def __init__(self, main):
        self.path = os.path.join(main, *LIST.split("/"))
        self.dir = os.path.dirname(self.path)

    def read(self):
        rows = []
        if os.path.exists(self.path):
            for text in open(self.path, encoding="utf-8", errors="replace"):
                try:
                    row = json.loads(text)
                    fine = all(isinstance(row[k], str) and "\0" not in row[k] and "\n" not in row[k] for k in ("id", "text", "who", "at", "file", "line", "status", "told"))
                    datetime.date.fromisoformat(row["at"])
                    json.dumps(row, ensure_ascii=False).encode()
                    if fine and re.fullmatch(VALUES[row["due"]["kind"]], row["due"]["value"]):
                        rows.append(row)
                except (ValueError, KeyError, TypeError):  # not ours, or edited by hand
                    pass
        return rows

    def __enter__(self):
        if not os.path.isdir(self.dir):
            os.makedirs(self.dir, exist_ok=True)
            with open(os.path.join(self.dir, ".gitignore"), "w") as out:
                out.write("*\n")
        self.lock = open(os.path.join(self.dir, ".lock"), "w")
        if fcntl:
            fcntl.flock(self.lock, fcntl.LOCK_EX)
        self.rows = self.read()
        self.before = json.dumps(self.rows)
        return self

    def __exit__(self, *error):
        if error[0] is None and json.dumps(self.rows) != self.before:
            tmp = f"{self.path}.{os.getpid()}"
            with open(tmp, "w", encoding="utf-8") as out:
                out.writelines(json.dumps(r, ensure_ascii=False) + "\n" for r in self.rows)
            os.replace(tmp, self.path)
        self.lock.close()

    def add(self, row):
        self.rows = [r for r in self.rows if r["id"] != row["id"]] + [row]


def holds(root, row):
    try:
        return row["line"] in open(os.path.join(root, row["file"]), encoding="utf-8", errors="replace").read()
    except (OSError, ValueError):
        return False


def here_of(rows, root):
    """The open rows this checkout has, and {id: file} for those whose comment moved: another branch or worktree may still hold the rest."""
    rows = [r for r in rows if r["status"] == "open"]
    here = [r for r in rows if not r["line"] or holds(root, r)]
    missing, moved = [r for r in rows if r not in here], {}
    if missing:
        out = git(root, "grep", "-zIF", "--no-color", "--untracked", "-f", "-", feed="".join(r["line"] + "\n" for r in missing))
        hits = [x.split("\0", 1) for x in out.split("\n") if "\0" in x]
        for r in missing:
            name = next((name for name, text in hits if r["line"] in text), None)
            if name is not None:
                moved[r["id"]] = name
                here.append({**r, "file": name})
    # A file written anew before the old one was deleted has a row for each.
    return list({(r["file"], r["line"]) if r["line"] else r["id"]: r for r in reversed(here)}.values())[::-1], moved


def flat(text):
    return " ".join(str(text).split())


def new_row(text, today, due, who="claude", source="", file="", line=""):
    key = f"{file}\0{line}" if line else text
    return {"id": hashlib.sha256(key.encode()).hexdigest()[:6], "text": text, "who": who, "from": source, "at": today.isoformat(), "due": due, "file": file, "line": line, "status": "open", "told": ""}


def shown(row, why=""):
    where = f", {row['file']}" if row["file"] else ""
    note = f" ({why}{where})" if why else f" ({row['due']['kind']} {row['due']['value']}{where})" if row["due"]["kind"] != "none" else f" ({row['file']})" if where else ""
    return flat(f"{row['id']}  {'yours: ' if row['who'] == 'you' else ''}{row['text']}{note}").replace(" ", "  ", 1)


def comment_text(line):
    text = re.sub(r"^.*?\b(?:TODO|FIXME)\b[:\s]*|^.*?(?://|#|--|/?\*|<!--)\s*", "", line, count=1).strip()
    return flat(re.sub(r"\s*(?:\*/\}?|-->|\*\)|#}|--}})\s*$", "", text))[:200]


def lines_around(path, text):
    """The whole lines an Edit's new text stands on, for it may be half a comment; the text itself when the file no longer has it."""
    try:
        body = open(path, encoding="utf-8", errors="replace").read() if text else ""
    except OSError:
        body = ""
    at = body.find(text) if text else -1
    if at < 0:
        return text
    end = body.find("\n", at + len(text))
    return body[body.rfind("\n", 0, at) + 1:end if end >= 0 else len(body)]


def capture(payload, today):
    tool = payload.get("tool_input") or {}
    path = tool.get("file_path") or ""
    top, main = home(os.path.dirname(path) if os.path.isdir(os.path.dirname(path)) else payload.get("cwd") or ".")
    rel = os.path.relpath(os.path.realpath(path), os.path.realpath(top)) if top else ""
    if not top or rel.startswith("..") or rel.startswith(".cc-artifacts"):
        return
    new, old = "", ""
    for e in tool.get("edits") or [tool]:
        was, now = str(e.get("old_string") or ""), str(e.get("new_string") or e.get("content") or "")
        whole = lines_around(path, now) if "new_string" in e else now
        new, old = new + whole + "\n", old + whole.replace(now, was) + "\n" + was + "\n"
    rows = {}
    for line in dict.fromkeys(x.strip() for x in new.split("\n")):
        if len(line) <= MAX_LINE and COMMENT.search(line) and VERB.search(line):
            due = condition(line, today)
            if due["kind"] != "none":
                row = new_row(comment_text(line), today, due, source="a comment", file=rel, line=line)
                rows[row["id"]] = row
    if not rows or subprocess.run(["git", "-C", top, "check-ignore", "-q", rel]).returncode == 0:
        return
    # Not new: what the edit replaced, what the last commit has (a Write names no old text), and what waits for something that has come.
    known = {x.strip() for x in (old + "\n" + git(top, "show", f"HEAD:{rel}")).split("\n")}
    came = reasons([{**r, "at": "2000-01-01"} for r in rows.values()], top, today)
    rows = [r for r in rows.values() if r["line"] not in known and r["id"] not in came]
    if rows:
        with List(main) as held:
            for row in rows:
                same = [r for r in held.rows if r["line"] == row["line"] or (r["file"] == rel and r["text"] == row["text"] and r["due"] == row["due"])]
                twin = next((r for r in same if r["file"] == rel or not holds(top, r)), None)
                if twin is None:
                    held.add(row)
                else:  # there already, closed by hand, moved here, or with other code on its line
                    twin.update(file=rel, line=row["line"])


def told(held, top, main, today, only_new):
    """The due rows with their reasons; with only_new, those not told this week, marked told."""
    here, moved = here_of(held.read(), top)
    why = reasons(here, top, today)
    due = [r for r in here if r["id"] in why]
    week, old = ((today - datetime.timedelta(days=n)).isoformat() for n in (TELL_DAYS, KEEP_DAYS))
    more = 0
    if only_new:
        due = [r for r in due if r["told"] <= week]
        due, more = due[:MAX_TOLD], max(0, len(due) - MAX_TOLD)
    seen, now = {r["id"] for r in here}, {r["id"] for r in due}
    if os.path.exists(held.path):
        with held:
            for r in held.rows:
                r["file"] = moved.get(r["id"], r["file"])
                if r["id"] in seen:
                    r["seen"] = today.isoformat()
                if only_new and r["id"] in now:
                    r["told"] = today.isoformat()
            held.rows = [r for r in held.rows if max(r["at"], r.get("seen", ""), r.get("closed", "")) > old]
    return here, why, due, more


def main(argv):
    today = datetime.date.fromisoformat(os.environ["LATER_TODAY"]) if os.environ.get("LATER_TODAY") else datetime.date.today()
    if argv[:1] == ["capture"]:
        return capture(json.load(sys.stdin), today)
    words, flags, i = [], {}, 1
    while i < len(argv):
        if argv[i] in ("--all", "--new"):
            flags[argv[i]] = True
        elif argv[i] in ("--when", "--who", "--from", "--file", "--line", "--why") and i + 1 < len(argv):
            flags[argv[i]] = argv[i + 1]
            i += 1
        elif argv[i].startswith("--"):
            return usage()
        else:
            words.append(argv[i])
        i += 1
    top, main_root = home(os.getcwd())
    if not top:
        print("later: not a git repository", file=sys.stderr)
        return 3
    command, held = argv[0] if argv else "", List(main_root)
    if command == "add" and len(words) == 1 and flags.get("--who", "claude") in ("you", "claude") and bool(flags.get("--file")) == bool(flags.get("--line")):
        due = given(flags["--when"], today) if flags.get("--when") else condition(words[0], today)
        row = new_row(flat(words[0]), today, due, flags.get("--who", "claude"), flags.get("--from", ""), flags.get("--file", ""), flags.get("--line", "").strip())
        with held:
            held.add(row)
        print("added " + shown(row))
        if due["kind"] == "none":
            print("later: no release, date or PR read in that, so it is listed but never called due")
        return 0
    if command == "done" and len(words) == 1:
        with held:
            row = next((r for r in held.rows if r["id"] == words[0] and r["status"] == "open"), None)
            if row:
                row.update(status="done", closed=today.isoformat(), why=flags.get("--why", ""))
        print("closed " + shown(row) if row else f"later: no open row {words[0]}", file=sys.stdout if row else sys.stderr)
        return 0 if row else 1
    if command not in ("list", "due") or words:
        return usage()
    if git(main_root, "ls-files", LIST):
        print(f"later: {LIST} is committed, so it is somebody else's list and is not read", file=sys.stderr)
        return 0
    here, why, due, more = told(held, top, main_root, today, bool(flags.get("--new")))
    if command == "due":
        for r in due:
            print(shown(r, why[r["id"]]))
        if more:
            print(f"------  and {more} more: later.py due")
        return 0
    open_ = [r for r in here if r["id"] not in why]
    rows = held.read()
    ids = {r["id"] for r in here}
    away = [r for r in rows if r["status"] == "open" and r["id"] not in ids] if flags.get("--all") else []
    closed = [r for r in rows if r["status"] != "open"] if flags.get("--all") else []
    for title, some in (("Due now", due), ("Open", open_), ("Not in this checkout", away), ("Closed", closed)):
        if some:
            print(title + ":")
            for r in some:
                print("  " + shown(r, why.get(r["id"], "")) + (f": {r.get('closed', '')} {r.get('why', '')}".rstrip() if r["status"] != "open" else ""))
    if not due and not open_:
        print("nothing put off")
    return 0


def usage():
    print(open(__file__, encoding="utf-8").read().split("# Usage:\n")[1].split("import ")[0], file=sys.stderr, end="")
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]) or 0)
