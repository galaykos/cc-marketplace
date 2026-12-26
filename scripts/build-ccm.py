#!/usr/bin/env python3
"""build-ccm.py [--out DIR] [--tests]: builds the four ccm-* plugins and their own marketplace (name: ccm) from plugins/, by default into dist/ccm.
Skills, commands and agents land at each new plugin's root; every old plugin's hooks and scripts keep their layout under parts/<old name>/. Last, scripts/ccm-edits/*.txt puts in the fixes only these four get.
Fails on a leftover old name, version or install check, a folded skill called a skill, a path, README section or ccm-x:name that resolves to nothing, or a
rewrite whose anchor is gone. Misses: an old name in plain prose ("the taskmaster pipeline"), and the path of a test harness, which does not ship.
"""
import argparse, json, os, posixpath, re, shutil, subprocess, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "plugins"
MARKET, MAIN_MARKET = "ccm", "cc-plugins-marketplace"  # the main marketplace lists the four from the ccm branch, so install lines name it
# An install is pinned to its version, so each commit gets a new one; digits and dots only, as skill-router tells a version folder by that.
VERSION = "0.1." + (subprocess.run(["git", "rev-list", "--count", "HEAD"], cwd=ROOT, capture_output=True, text=True).stdout.strip() or "0")

GROUPS = {
    "ccm-work": ("taskmaster task-runner overseer approaches code-architecture git-workflow debugging testing brain hindsight "
                 "ultra-deep-research").split(),
    "ccm-code": "code-review security resilience api-design database devops laravel web-dev stack-scan".split(),
    "ccm-design": "ui-ux ui-libraries craft-layer design-kit".split(),
    "ccm-guard": "secret-scanning candor ask-ledger skill-router session-hud".split(),
    "ccm-updater": ["plugin-updater"],
}
ABOUT = {
    "ccm-work": "Plan, run and finish work: clarify a task, write a spec and task cards, run them with checks, debug, test, research, and finish "
                "the branch. Also runs whole products milestone by milestone.",
    "ccm-code": "Code review and stack rules: reviews any diff, and carries the security, resilience, API, database, DevOps, Laravel, React, "
                "Next.js and React Native rules a review or an edit needs, plus installed-version and dependency checks.",
    "ccm-design": "Design and build interfaces: themes, components, accessibility, component libraries, crafted landing pages with motion and "
                  "rendered art, and local design boards, decks, films and artifacts.",
    "ccm-guard": "Session guards: blocks secrets, checks claims before a turn ends, tracks what was asked, points at the skill a file needs "
                 "and shows a status display.",
    "ccm-updater": "Updates the local-scope plugins of the project you open, at every session start and when you ask. Nothing else.",
}
KEYWORDS = {"ccm-work": ["planning", "process", "pipeline"], "ccm-code": ["review", "quality", "backend", "frontend"],
            "ccm-design": ["ui-ux", "frontend"], "ccm-guard": ["security", "hooks", "tooling"], "ccm-updater": ["tooling", "hooks"]}
NEW_OF = {old: new for new, olds in GROUPS.items() for old in olds}
NEWS = "|".join(new[4:] for new in GROUPS)
# Another set ships one hook of a part: ccm-guard keeps the guard on commands that accept unread plugin changes.
BORROWED = {"ccm-guard": [("plugin-updater", "hooks/accept-guard.sh")]}
LENT = {entry for entries in BORROWED.values() for entry in entries}
LENT_TESTS = {(old, f"scripts/__tests__/{Path(rel).stem}.test.sh") for old, rel in LENT}

# (old plugin, command) -> new command name, where two commands would share one.
RENAMED = {
    ("security", "review"): "security-audit", ("api-design", "review"): "api-review", ("devops", "review"): "devops-review",
    ("resilience", "review"): "resilience-review", ("task-runner", "plan"): "dry-run", ("craft-layer", "audit"): "craft-audit",
    ("craft-layer", "motion"): "motion-kit",
}
# (old plugin, skill) -> (host skill, when to read it). The skill becomes references/<skill>/guide.md of its host.
FOLDED = {
    ("approaches", "build-vs-buy"): ("approach-deliberation", "A generic capability: auth, queues, search, CSV, payments, validation"),
    ("approaches", "pattern-selection"): ("approach-deliberation", "Weighing or naming a design pattern"),
    ("approaches", "rollout-planning"): ("approach-deliberation", "Shipping a user-facing or data-touching change in stages"),
    ("code-architecture", "solid-principles"): ("low-cognitive-load", "A SOLID audit of classes, interfaces or module boundaries"),
    ("code-architecture", "yagni-check"): ("low-cognitive-load", "Code or a design that looks premature or over-engineered"),
    ("code-architecture", "domain-modeling"): ("system-design", "Bounded contexts, aggregates, entities, domain events"),
    ("git-workflow", "review-exchange"): ("branch-completion", "Acting on review comments, or asking for a review"),
    ("git-workflow", "worktree-isolation"): ("branch-completion", "Work that needs its own worktree"),
    ("testing", "tdd"): ("testing-best-practices", "Test-first work: red, green, refactor"),
    ("resilience", "event-driven"): ("resilience-design", "Brokers, queues, outbox, sagas, dead letters"),
    ("resilience", "observability-design"): ("resilience-design", "Logs, metrics, traces, health checks, alerts"),
    ("security", "data-privacy"): ("security-review", "Personal data, consent, retention, GDPR or CCPA"),
    ("database", "mariadb-best-practices"): ("sql-best-practices", "The engine is MariaDB"),
    ("ui-libraries", "aceternity-best-practices"): ("component-libraries", "Aceternity UI, Magic UI or React Bits"),
    ("ui-libraries", "astryx-best-practices"): ("component-libraries", "Astryx (@astryxdesign/*)"),
    ("ui-libraries", "mui-best-practices"): ("component-libraries", "Material UI (@mui/*)"),
    ("ui-libraries", "primereact-best-practices"): ("component-libraries", "PrimeReact, or a v10 to v11 migration"),
}
FOLDED_NAMES = {name for _, name in FOLDED}
NAME_ALT = "|".join(sorted(FOLDED_NAMES, key=len, reverse=True))
# Entries the new set leaves out, and where a mention of one goes instead (None: the line that names it is patched below).
DROPPED = {
    ("approaches", "pattern"): "approach-deliberation", ("approaches", "rollout"): "approach-deliberation",
    ("code-architecture", "solid"): "low-cognitive-load", ("code-architecture", "yagni"): "low-cognitive-load",
    ("code-architecture", "system-architect"): "system-design",
    ("resilience", "performance-engineer"): "ccm-work:task-executor", ("resilience", "observability-engineer"): "ccm-work:task-executor",
    ("stack-scan", "suggest"): "vercel-skills-scout", ("stack-scan", "plugin-scout"): "installed-versions",
}
# (old plugin, dropped command) -> (its guide, when its steps apply, the command's words that make no sense in a guide). The build appends the steps, so they follow the command file.
STEPS = {
    ("approaches", "pattern"): ("pattern-selection", "The user asked which pattern fits", [
        ("Invoke the pattern-selection skill from this plugin, then respond to $ARGUMENTS (if empty, ask\nfor the problem in one paragraph first: what keeps changing or breaking, not the pattern in\nmind) with:",
         "With no problem named, ask for it in one paragraph first: what keeps changing or breaking, not the pattern in\nmind. Then answer with:"),
        ("3. The skill's **Gate**", "3. This guide's **Gate**")]),
    ("approaches", "rollout"): ("rollout-planning", "The user asked for a rollout plan", [
        ("from $ARGUMENTS. If empty, ask the user what is", "from the request. If it names none, ask the user what is"),
        ("Apply the rollout-planning skill from this plugin:", "Apply this guide:"), ("the skill's skip bucket", "this guide's skip bucket")]),
    ("code-architecture", "solid"): ("solid-principles", "The user asked for a SOLID audit", [
        ("Invoke the solid-principles skill from this plugin against $ARGUMENTS (a file, module, or design\ndescription), or the current uncommitted diff if no argument is given. Steps:",
         "Audit the file, module or design the user named, or the current uncommitted diff when they named none:"),
        ("1. Invoke the solid-principles skill and apply its detection cues", "1. Apply this guide's detection cues")]),
    ("code-architecture", "yagni"): ("yagni-check", "The user asked for a YAGNI audit", [
        ("Invoke the yagni-check skill from this plugin against $ARGUMENTS (a file, module, or design\ndescription), or the current uncommitted diff if no argument is given. Steps:",
         "Audit the file, module or design the user named, or the current uncommitted diff when they named none:"),
        ("1. Invoke the yagni-check skill and apply its red-flag list", "1. Apply this guide's red-flag list")]),
}
MEASURED = 'a before and an after number for each fix, or "not measured" and why'
# Files of a dropped skill that ship under another one.
MOVED = {("stack-scan", f"skills/plugin-scout/references/{name}.md"): f"skills/vercel-skills-scout/references/{name}.md" for name in ("official-complements", "outside-tools")}
DROPPED_FILES = {("stack-scan", "scripts/sync-plan.sh"), ("plugin-updater", "skills/update-plugins/SKILL.md")}  # the second has its own text in ccm-edits/files
DESCRIPTIONS = {  # host skill -> its description, the words that reach each of its guides included
    "approach-deliberation": ('Use before file-level planning when the shape of a change is still open — a new capability, a refactor, rewrite, migration or rework, '
        '"what\'s the best way to…". Also when choosing between writing it and using a package or service (CSV import, auth, payments, search), when '
        'asking which design pattern fits, and when a change must reach users in stages (5% first, feature flag, canary, quick rollback). Which files '
        'to touch: ccm-work:plan-before-code.'),
    "low-cognitive-load": ('Use when writing or reviewing code for readability, or asked to clean up a function or make it easier to follow — long functions, deep '
        'nesting, clever one-liners, unclear names, duplication versus abstraction (KISS, DRY, rule of three). Also when something looks '
        'over-engineered or built for a need nobody has yet (YAGNI), and for a SOLID check of classes, interfaces or module boundaries.'),
    "system-design": ('Use when shaping system-level structure, before or during implementation — whether something should be its own service, who owns which data, '
        'scaling, caching, sync or async integration, single points of failure. Also when modeling a business domain (DDD): bounded contexts, what is '
        'its own aggregate, value objects, domain events. Code modules are plan-before-code.'),
    "branch-completion": ('Use when the work on a branch is done and needs a destination ("open a PR", "merge it", "ship this branch"), when PR review comments need '
        'answering or acting on, when several branches or PRs should become one, when the next milestone stacks on a branch not yet merged, or when '
        'two pieces of work must not share a checkout — a hotfix while a feature is half done, a worktree.'),
    "testing-best-practices": ('Use when writing, fixing or reviewing tests in any stack — what to test and how much, Pest/PHPUnit, Vitest/Jest with testing-library and '
        'msw, Playwright/Dusk e2e, what to mock, coverage, a test that fails only sometimes, only in the full suite or only on some dates. Also when '
        'asked to write the test first (TDD, red-green-refactor).'),
    "resilience-design": ('Use when code calls something that can be down, slow or called twice — a third-party API, a webhook, a queue, a database, a background job: '
        'timeout, retry, backoff, circuit breaker, fallback. Also when publishing or consuming events (Kafka, RabbitMQ, SQS, outbox, saga, dead '
        'letters), and when nobody can see what production does: logging, metrics, tracing, health checks, alerts.'),
    "security-review": ('Use when reviewing or fixing web application code for security — whether one user or tenant can reach another\'s data (policies, IDOR, '
        'multi-tenancy), injection, SSRF, XSS, mass assignment, file uploads, CSRF, secrets, session cookies, dependency audit — in PHP/Laravel or '
        'JS/Vue. Also when a customer wants their data deleted or exported, or code stores personal data, consent or retention periods (GDPR, CCPA). '
        'Before any code exists: threat-modeling.'),
    "sql-best-practices": ('Use when writing or reviewing SQL, a migration or a schema on any engine — PostgreSQL, MySQL, MariaDB and Galera (their own guide here) — or '
        'a Prisma, Drizzle or Eloquent schema: joins, NULLs, indexes, isolation, keyset pagination, parameters, normalization, a migration that must '
        'not lock or lose data, connection-pool size, dates and time zones, pgvector search. A query that is merely slow: performance-tuning.'),
    "component-libraries": ('Use when building or reviewing UI on a React, Vue or Svelte component library. Guides for Material UI (MUI, @mui/*), PrimeReact (and its v10 '
        'to v11 migration), Astryx, Aceternity UI, Magic UI and React Bits; rules for Base UI, Radix, Reka UI, React Aria, Ark, Headless UI, Bits UI, '
        'Mantine, Chakra, Ant Design, HeroUI, PrimeVue, Vuetify, Element Plus, and official design systems (GOV.UK, USWDS, Polaris, Carbon, '
        'Atlassian).'),
}
SKIP_TOP = {".claude-plugin", ".chassis.json", "CHANGELOG.md", "README.md", "ROADMAP.md", "evals", "tests", "tsconfig.json", "__pycache__"}
TEXT = {".md", ".sh", ".py", ".mjs", ".js", ".ts", ".tsx", ".json", ".tsv", ".html", ".css", ".txt", ".yml", ".yaml", ".jsonl", ""}


def fail(msg):
    sys.exit("build-ccm: " + msg)


def replace_required(text, old, new, where):
    if old not in text:
        fail(f"{where}: anchor is gone: {old[:90]!r}")
    return text.replace(old, new)


def inventory():
    """(old plugin, name) -> kinds, for every skill, command, agent and lane hook."""
    names = {}
    for old in NEW_OF:
        for kind, pattern in (("skill", "skills/*/SKILL.md"), ("command", "commands/*.md"), ("agent", "agents/*.md")):
            for f in sorted((SRC / old).glob(pattern)):
                names.setdefault((old, f.parent.name if kind == "skill" else f.stem), set()).add(kind)
        lane = SRC / old / "lane.tsv"
        for line in lane.read_text().splitlines() if lane.exists() else []:
            cols = line.split("\t")
            if len(cols) > 1 and cols[1] == "hook" and cols[0].startswith(old + ":"):
                names.setdefault((old, cols[0].split(":", 1)[1]), set()).add("hook")
    return names


NAMES = inventory()


def new_token(old, name, prose=False, slash=False):
    new, key = NEW_OF[old], (old, name)
    if key in DROPPED and not (key in FOLDED):
        to = DROPPED[key]
        return to if ":" in to else f"{new}:{to}"
    if key in FOLDED and "command" not in NAMES[key]:
        host = FOLDED[key][0]
        return f"{new}:{host}" + (f" ({name} guide)" if prose else "")
    if key in RENAMED and (slash or NAMES[key] == {"command"}):
        return f"{new}:{RENAMED[key]}"
    return f"{new}:{name}"


TOKEN = re.compile(r"(?<![\w.@-])(/?)(" + "|".join(sorted(NEW_OF, key=len, reverse=True)) + r"):([a-z][a-z0-9-]*)(?![\w-])")
ALT = "|".join(sorted(NEW_OF, key=len, reverse=True))

# "the X plugin", "when X is installed": what Claude checks before it uses another plugin. Card roles such as `security` stay.
WHEN_INSTALLED = r"(?=\s+plugins?\b|\s+(?:is|are)(?:\s+not)?\s+(?:installed|enabled|absent)\b|(?:\s+[\w`-]+){0,3},?\s+when\s+(?:that\s+plugin\s+is\s+)?installed\b|\s+(?:not\s+)?installed\b)"
PLUGIN_WORD = re.compile(rf"(?<![\w/.:@-])(`?)({ALT})(`?){WHEN_INSTALLED}")
# What the build refuses afterwards: an old plugin's version compared, or an old plugin asked for.
OLD_VERSION = re.compile(rf"\b({ALT}|ccm-(?:{NEWS}))\b(?:[`*'’)(,]|\s|≥|>=?|<=?|\b(?:s|plugin|cards|is|at|least|before|since|from|older|newer|than|prior|to|version|v)\b){{1,8}}v?0\.\d+(?:\.\d+|\+)", re.I)
OWN_WORD = "|".join(n for n in NEW_OF if "-" in n or n in ("taskmaster", "candor", "hindsight", "overseer"))  # "no testing" is English
OLD_CHECK = re.compile(rf"(?<![\w/.:@-])`?({ALT})`?(?:{WHEN_INSTALLED}|\s+(?:is|are)(?:\s+(?:not|already))?\s+(?:available|present|loaded|missing)\b|\s+if\s+installed\b)"
                       rf"|\b(?:without|if you have)\s+`?({ALT})`?(?=[\s,;:.)?])|\bno\s+`?({OWN_WORD})`?(?=[/\s,;:.)?])(?!\s+docs)", re.I)
# A folded skill sent for as a skill, whatever the rewriter did.
OLD_SKILL = re.compile(rf"`({NAME_ALT})`(?!\s+guide)|\b({NAME_ALT})\s+skill\b|\bskills/({NAME_ALT})/SKILL|\bSkill\(\W?({NAME_ALT})\b", re.I)


def map_rel(old, rel):
    """New path inside the new plugin for a file or directory of an old one; None when it is left out."""
    if (old, rel) in MOVED:
        return MOVED[(old, rel)]
    parts = rel.split("/")
    if parts[0] == "skills" and len(parts) > 1:
        key, rest = (old, parts[1]), parts[2:]
        if key in FOLDED:
            rest = ["guide.md"] if rest == ["SKILL.md"] else rest
            return "/".join(["skills", FOLDED[key][0], "references", parts[1], *rest])
        return None if key in DROPPED else rel
    if parts[0] in ("commands", "agents") and len(parts) == 2:
        key = (old, parts[1][:-3])
        if key in DROPPED:
            return None
        return f"commands/{RENAMED[key]}.md" if parts[0] == "commands" and key in RENAMED else rel
    if parts[0] in ("skills", "commands", "agents"):
        return rel
    if parts[0] == "tests" and len(parts) == 2:  # claude plugin test reads the plugin's own tests/
        return f"tests/{old}-{parts[1]}"
    return f"parts/{old}/{rel}" if rel not in ("", ".") else f"parts/{old}"


def rewrite_relative(old, rel, new_rel, text):
    """A ../ path that resolves in the old plugin points at the same file in the new one."""
    base, new_base = posixpath.dirname(rel), posixpath.dirname(new_rel)

    def sub(m):
        raw = m.group(0).rstrip(".,;:")
        tail = m.group(0)[len(raw):]
        target = posixpath.normpath(posixpath.join(base, raw))
        if target.startswith("..") or not any((SRC / old / (target + ext)).exists() for ext in ("", ".ts", ".tsx")):
            return m.group(0)
        mapped = map_rel(old, target)
        if mapped is None:
            return m.group(0)
        out = posixpath.relpath(mapped, new_base) + ("/" if raw.endswith("/") else "")
        return out + tail
    return re.sub(r"(?<![\w$}./])(?:\.\./)+[\w@][\w.@/-]*", sub, text)


def rewrite_root(old, text, script):
    r"""The plugin-root variable is the new plugin's root in prose, and parts/<old> in a hook (hooks.json sets it so)."""
    var = "$" + "{CLAUDE_PLUGIN_ROOT}"
    if script:
        text = text.replace("/../skills/", "/../../../skills/").replace('"..", "skills"', '"..", "..", "..", "skills"')
        return re.sub(re.escape(var) + r"/(skills|commands|agents)/", lambda m: f"{var}/../../{m.group(1)}/", text)

    def sub(m):
        path = m.group(1)
        if path.startswith("../.."):
            return m.group(0)
        if path.startswith("../"):
            sibling, _, rest = path[3:].partition("/")
            if sibling not in NEW_OF:
                return m.group(0)
            base = var if NEW_OF[sibling] == NEW_OF[old] else f"{var}/../{NEW_OF[sibling]}"
            clean = rest.rstrip("/.,;:")
            mapped = map_rel(sibling, clean) if clean else f"parts/{sibling}"
            return f"{base}/{mapped or 'parts/' + sibling + '/' + clean}{rest[len(clean):]}"
        clean = path.rstrip("/.,;:")
        if (SRC / old / clean).exists():
            mapped = map_rel(old, clean)
            return f"{var}/{mapped}{path[len(clean):]}" if mapped else m.group(0)
        return m.group(0) if path.split("/")[0] in ("skills", "commands", "agents") else f"{var}/parts/{old}/{path}"
    return re.sub(re.escape(var) + r"/([\w./<>@*-]*)", sub, text)


BARE = re.compile(rf"(?:(`?)({ALT})\1((?:'s)?\s+`))?(?<![\w/.$}}<>*@-])(?:({ALT})/)?((?:template|scripts|hooks|types|skills|commands|agents)/[\w./@-]*\w/?)")
# "X's reviewer", "plan-before-code (X)", "X absent": where Claude goes to find something. "the testing's clock" is a card role, and X's root is the folder parts/X.
OWNER = re.compile(rf"(?<!\bthe )(?<![\w/.:@<$-])(`?)({ALT})(`?)(?='s\b(?!\s+root\b)|,? (?:absent|not installed)\b)|(?<=[\w`] \()({ALT})(?=\))")


# "the X skill", `X`, X: a folded skill named without its plugin. event-driven and the like are plain English too, so those count only in backticks or before "skill".
PLAIN_ENGLISH = {"event-driven", "build-vs-buy", "tdd"}
GUIDE_WORD = re.compile(rf"(?<![\w/:.@,-])(?:(`)(?P<ticked>{NAME_ALT})`|(?<!`)(?P<bare>{NAME_ALT})(?![\w/,`-]))(\s+skill\b)?(?!\s+(?:skill|guide)\b)")
HOST_OF = {name: (NEW_OF[old], host) for (old, name), (host, _) in FOLDED.items()}


def name_guides(new_rel, text):
    """In the host's own folder a folded skill is "the X guide", its bare name kept; elsewhere it is its host's: "`resilience-design` skill (event-driven guide)"."""
    def sub(m):
        tick, name, skill = m.group(1) or "", m["ticked"] or m["bare"], m.group(4) or ""
        if name in PLAIN_ENGLISH and not (tick or skill):
            return m.group(0)
        host = HOST_OF[name][1]
        if new_rel.startswith(f"skills/{host}/"):
            if not (tick or skill):
                return name
            before = text[:m.start()]
            article = "" if skill or re.search(r"(?:\bthe|'s)\s$", before) else "The " if before.endswith("\n\n") else "the "
            return f"{article}{tick}{name}{tick} guide"
        return f"{tick}{host}{tick}{skill} ({name} guide)"
    return "\n".join(l if re.match(r"(bestpractices-skill|skills):", l) else l for l in GUIDE_WORD.sub(sub, text).split("\n"))


def rewrite_prose(old, rel, text):
    """A path or owner written without the root variable: `scripts/x.sh` sits under parts/<old>, and X's skill is now the new plugin's."""
    def path(m):
        tick, owner, gap, folder, target = m.groups()
        src = folder or owner or old
        mapped = map_rel(src, target.rstrip("/"))  # the harnesses do not ship, so their old paths stay
        if not mapped or "__tests__" in target or (SRC / old / posixpath.dirname(rel) / target).exists() or not (SRC / src / target).exists():
            return m.group(0)
        out = (NEW_OF[folder] + "/" if folder else "") + mapped + ("/" if target.endswith("/") else "")
        return f"{tick}{NEW_OF[owner]}{tick}{gap}{out}" if owner else out
    text = BARE.sub(path, text)
    text = OWNER.sub(lambda m: NEW_OF[m.group(4)] if m.group(4) else m.group(1) + NEW_OF[m.group(2)] + m.group(3), text)
    text = re.sub(r"(ccm-\w+)('s [^()\n.;]{1,30}?(?:,| —)) (when|with) \1\s+(?:is )?installed", r"\1\2 when installed", text)
    return text if rel.startswith("agents/") else name_guides(map_rel(old, rel) or rel, text)  # an agent looks its rubric up by name, guide included


# In a script: "X's scripts/y.sh" (the apostrophe may be spelled '"'"' or '\'' inside a quoted string), and the label a hook opens its message with.
OWNED = re.compile(rf"(?<![\w/.:@$-])({ALT})('\"'\"'|'\\\\''|')s ([\w./-]+)")
OPENS = r"(?=: \S| (?:intake:|brief check|dispatch check|scope-lock:|blocked|denied|sent the turn|let the turn|kept|redacted|left an))"
LABEL = re.compile(rf"([\"'`(}}]|ℹ |\\n)({ALT}){OPENS}")


def owned(m):
    old, quote, target = m.groups()
    path = target.rstrip(".,;:")
    for folder in ("", "scripts/", "commands/"):
        if (SRC / old / (folder + path)).exists():
            return f"{NEW_OF[old]}{quote}s {map_rel(old, folder + path) or path}{target[len(path):]}"
    return f"{NEW_OF[old]}{quote}s {target}"


def rewrite(old, rel, new_rel, text):
    script = Path(rel).suffix in (".sh", ".py", ".mjs", ".js", ".ts", ".tsx")
    prose = Path(rel).suffix == ".md"
    text = rewrite_relative(old, rel, new_rel, text)
    text = rewrite_root(old, text, script and new_rel.startswith("parts/"))
    if Path(rel).suffix in (".ts", ".tsx"):
        text = text.replace("$" + "{$.plugin.root}/", "$" + "{$.plugin.root}/parts/" + old + "/")

    def token(m):
        slash, plugin, name = m.groups()
        if (plugin, name) not in NAMES:
            return m.group(0)
        if rel == "kinds.tsv":  # program.sh matches a pin by skill name, a folded one as its guide
            return f"{NEW_OF[plugin]}:{name}"
        return slash + new_token(plugin, name, prose, bool(slash))
    text = TOKEN.sub(token, text)
    text = re.sub(rf"(?<![\w.@/-])({ALT}):(?=<)", lambda m: NEW_OF[m.group(1)] + ":", text)
    text = re.sub(rf"(?<![\w-])({ALT})@{MAIN_MARKET}", lambda m: f"{NEW_OF[m.group(1)]}@{MAIN_MARKET}", text)
    if "__tests__" in rel:  # an assertion quotes the message the rules below rewrite
        text = re.sub(rf"(?<![\w/.@$-])({ALT})(?:{OPENS}|(?= is (?:not )?enabled| is installed\)))", lambda m: NEW_OF[m.group(1)], OWNED.sub(owned, text))
        text = re.sub(rf"(?<![\w/.-])({ALT})@", lambda m: NEW_OF[m.group(1)] + "@", text)
        text = re.sub(rf"(?<=/)({ALT})(?=/(?:\d|\*|\$v|skills/|agents/))", lambda m: NEW_OF[m.group(1)], text) if "/cache" in text else text
    if script and "__tests__" not in rel:
        text = OWNED.sub(owned, text)
        if rel.startswith("hooks/"):
            text = LABEL.sub(lambda m: m.group(1) + NEW_OF[m.group(2)], text)
    text = re.sub(rf"\[({ALT})\] ", lambda m: f"[{NEW_OF[m.group(1)]}] ", text)  # everywhere, so a script that looks for the label still finds it
    text = re.sub(rf"\\\[({ALT})\\\]", lambda m: f"\\[{NEW_OF[m.group(1)]}\\]", text)
    text = re.sub(rf'startswith\("({ALT})@"\)', lambda m: f'startswith("{NEW_OF[m.group(1)]}@")', text)
    if prose:
        text = PLUGIN_WORD.sub(lambda m: m.group(1) + NEW_OF[m.group(2)] + m.group(3), text)
        text = re.sub(rf"\b([Ww]ithout\s+`?)({ALT})(?=`?[\s,;:.)])", lambda m: m.group(1) + NEW_OF[m.group(2)], text)
    if (old, rel) in MOVED:  # its other backticked names are outside plugins, one of them also called code-review
        text = re.sub(rf"`({ALT})`(?! \((?:official|host))", lambda m: m.group(0) if m.group(1) == "code-review" else f"`{NEW_OF[m.group(1)]}`", text)
    if (old, rel) == ("overseer", "skills/overseer/references/capability-map.md"):
        text = re.sub(rf"`({ALT})`", lambda m: f"`{NEW_OF[m.group(1)]}`", text)
    text = text.replace("*/*/skills/<name>/SKILL.md" + "`", "*/*/skills/<name>/SKILL.md` (else `*/*/skills/*/references/<name>/guide.md`)")
    for old_text, new_text in PATCHES.get((old, rel), []):
        text = replace_required(text, old_text, new_text, f"{old}/{rel}")
    for old_text, new_text in SHARED_PATCHES:
        text = text.replace(old_text, new_text)
    return rewrite_prose(old, rel, text) if prose and "__tests__" not in rel else text


ROOT_VAR = "$" + "{CLAUDE_PLUGIN_ROOT}"
# The host fills the variable in a skill's or command's own text, never in a page the model opens with Read.
NO_VARIABLES = (f"Read expands no variables: `{ROOT_VAR}` on this page means this plugin's folder, the one that holds\n"
                "the `skills/` directory this file is in. Write its absolute path into a command before running it.")
GUIDE_LEAD = ("When the task fits a row, read that guide first. What this page says about skipping is about its own subject and\n"
              "does not bind a guide. A `references/...` path inside a guide is relative to that guide's own folder.")
# The copy of task-runner's run-state.sh another plugin finds through the registry sits under parts/.
SHARED_PATCHES = [
    ("wrote no per-session sentinel (a taskmaster before 0.56.0?); writing it here", "wrote no per-session sentinel; writing it here"),
    ('  if [ -f "$1/../task-runner/$f" ]; then\n    at="$1/../task-runner/$f"\n',
     '  if [ -f "$1/../task-runner/$f" ]; then\n    at="$1/../task-runner/$f"\n'
     '  elif [ -f "$1/../../../ccm-work/parts/task-runner/$f" ]; then\n    at="$1/../../../ccm-work/parts/task-runner/$f"\n'),
    ('[ -n "$p" ] && [ -f "$p/$f" ] && { at="$p/$f"; break; }', '[ -n "$p" ] && [ -f "$p/parts/task-runner/$f" ] && { at="$p/parts/task-runner/$f"; break; }'),
]
PATCHES = {
    ("candor", "hooks/gate.sh"): [(" with scripts/", " with ccm-work: parts/task-runner/scripts/"), ("(run.md step 4)", "(ccm-work: commands/run.md step 4)")],
    ("skill-router", "hooks/compact-capsule.sh"): [("only when candor is installed", "only when it is installed")],
    ("skill-router", "hooks/compact.ts"): [("(skill-router read it)", "(ccm-guard read it)")],
    ("stack-scan", "hooks/pins-core.ts"): [("read by stack-scan when", "read by ccm-code when")],
    ("web-dev", "hooks/expo-prebuild-guard.sh"): [("(web-dev react-native-best-practices,", "(ccm-code:react-native-best-practices,")],
    ("ui-libraries", "hooks/package-command-guard.sh"): [("(ui-libraries astryx-best-practices)", "(the astryx-best-practices guide of ccm-design:component-libraries)"),
        ("(ui-libraries primereact-best-practices, section 9)", "(the primereact-best-practices guide of ccm-design:component-libraries, section 9)")],
    ("craft-layer", "hooks/ultra-craft.sh"): [("Apply the craft-layer 'ultra-craft' skill", "Apply the ccm-design 'ultra-craft' skill")],
    ("taskmaster", "hooks/ultra.sh"): [("Apply the taskmaster 'ultra' skill", "Apply the ccm-work 'ultra' skill")],
    ("task-runner", "hooks/ultra-assess.sh"): [("Apply the task-runner ultra-assess contract", "Apply the ccm-work ultra-assess contract")],
    ("task-runner", "scripts/close-run.sh"): [("Stop gate (0.18.4+) checks", "Stop gate checks")],
    ("taskmaster", "scripts/index-lint.sh"): [("; task-runner reads", "; ccm-work reads")],
    ("task-runner", "scripts/review-skip.sh"): [('owed="code-review is enabled here', 'owed="ccm-code is enabled here'), ('owed="ui-ux is enabled here', 'owed="ccm-design is enabled here'), ("enabled code-review ||", "enabled ccm-code ||"), ("enabled ui-ux ||", "enabled ccm-design ||")],
    ("taskmaster", "hooks/remind.sh"): [("  cc_sibling_state() {\n", '  cc_sibling_state() {\n    [ -d "${CLAUDE_PLUGIN_ROOT:-/nonexistent}/../$1" ] && { echo yes; return 0; }\n')],
    ("plugin-updater", "scripts/plugin_updates.py"): [('f"plugin-updater: the', 'f"ccm-updater: the'), ('PLUGIN = "plugin-updater"', 'PLUGIN = "ccm-updater"')],
    ("code-architecture", "skills/drift-review/SKILL.md"): [
        ('`bash "<installPath>/scripts/run-state.sh" status --closed`, `<installPath>` from task-runner\'s row for\n'
         "  this project in `claude plugin list --json`, or, with no such row, no such script there, or one that\n  refuses `--closed` (task-runner before 0.69.2), the same two fields of",
         '`bash "' + ROOT_VAR + '/parts/task-runner/scripts/run-state.sh" status --closed`, or, when it prints neither, the same two fields of')],
    ("debugging", "skills/systematic-debugging/SKILL.md"): [
        ("The ccm-work plugin, when installed, makes this mechanical. Its script is not\nunder this plugin's root: take the `installPath` of the `testing@…` entry in\n"
         "`claude plugin list --json` (this project's entry, else the user-scope one), else the newest\n"
         "`${CLAUDE_CONFIG_DIR:-$HOME/.claude}/plugins/cache/*/testing/*/` that has the script, and run\n`bash \"<installPath>/scripts/red-proof.sh\"",
         "A script makes this mechanical. Run\n`bash \"" + ROOT_VAR + "/parts/testing/scripts/red-proof.sh\"")],
    ("ui-ux", "skills/shadcn-theming/SKILL.md"): [("No taskmaster →", "No ccm-work →"),
        ("in a source checkout, else the\n   `installPath` of its row in `claude plugin list --json`)", "in a source checkout, else `parts/taskmaster`\n   under the `installPath` of ccm-work's row in `claude plugin list --json`)")],
    ("taskmaster", "skills/grill/SKILL.md"): [("The cheapest bug is the one killed as a wrong assumption before a line existed.\n", "")],  # the longer paths need the room
    ("taskmaster", "skills/grill/references/amendments.md"): [('"<task-runner root>/scripts/', '"<plugin root>/parts/task-runner/scripts/'), ("two directories above the\nloaded coverage-check skill's.", "`parts/taskmaster` under the folder\ntwo above the loaded coverage-check skill's.")],
    ("ui-ux", "skills/theming-system/SKILL.md"): [
        ("craft-layer's\n`skills/motion-tiers/references/type-system.md` (find craft-layer's root as step 4 of\n`" + ROOT_VAR + "/commands/audit.md` does). Read it there; with craft-layer absent, say the\n"
         "contract was not consulted rather than rebuilding it.", "\n`" + ROOT_VAR + "/skills/motion-tiers/references/type-system.md`. Read it there rather than rebuilding it.")],
    ("ui-ux", "commands/build.md"): [
        ("When ccm-design is\n   installed (find its root as step 4 of `" + ROOT_VAR + "/commands/audit.md` does), hand\n   the worker the absolute Read path\n   `<root>/skills/", "Hand\n   the worker the absolute Read path\n   `" + ROOT_VAR + "/skills/"),
        ("`<root>/skills/information-design/` with the root found as for the sameness fingerprint\n     above (SKILL.md", "`" + ROOT_VAR + "/skills/information-design/` (SKILL.md"),
        ("; when ccm-design is\n     absent, say so in the result rather than silently building without the dense-UI floor.", "."),
        ("reui/aceternity/astryx/mui/primereact, or `component-libraries` for any other,", "reui, or `component-libraries` for any other library,")],
    ("ui-ux", "commands/audit.md"): [
        ('say "finish lint not run: ccm-design\n   not installed" (or "finish-lint.mjs absent").', 'say "finish lint not run:\n   finish-lint.mjs absent".'),
        ("4. **Finish lint, when craft-layer ships it.** Find craft-layer's root:\n   `" + ROOT_VAR + "/parts/craft-layer` in a source checkout; else the `installPath`\n"
         "   of the enabled `craft-layer@…` row in `claude plugin list --json` (this project's\n   `projectPath`, else user scope); else this marketplace's own copy,\n"
         "   `" + ROOT_VAR + "/../../craft-layer/<version>/`, the highest `<version>` with the\n   file by `sort -V` on that name alone. Only then\n"
         "   `${CLAUDE_CONFIG_DIR:-$HOME/.claude}/plugins/cache/*/craft-layer/<version>/`, the same\n   `sort -V` on `<version>`, saying it may be another marketplace's copy.\n",
         "4. **Finish lint.** craft-layer's root is `" + ROOT_VAR + "/parts/craft-layer`.\n")],
    ("task-runner", "skills/task-execution/references/ui-walk.md"): [
        ("~/.claude/plugins/cache/*/design-kit/<version>/", "~/.claude/plugins/cache/*/ccm-design/<version>/parts/design-kit/")],
    ("task-runner", "skills/delegation-contracts/references/role-floors.md"): [
        ("2. `" + ROOT_VAR + "/skills/delegation-contracts/references/role-floors.md`\n", "2. `" + ROOT_VAR + "/../ccm-work/skills/delegation-contracts/references/role-floors.md`\n"),
        ("It lives in `task-runner`,", "It lives in `ccm-work`,"), ("'*/task-runner/*/skills/", "'*/ccm-work/*/skills/"), ("ccm-work:system-design        opus\n", ""), ("task-runner 0.44.0 to 0.59.0 closed that gap", "An older release closed that gap"), (" 0.60.0 removed\nit:", " It was\nremoved:"),
        ("`system-architect` has no dispatcher file anywhere; it is auto-dispatched by the main\nthread from its `Use PROACTIVELY` description, and `code-reviewer` / `architecture-reviewer`\nare likewise auto-dispatchable outside task-runner. No skill", "`code-reviewer` and `architecture-reviewer` are auto-dispatched by the main thread from\ntheir `Use PROACTIVELY` descriptions outside task-runner. No skill")],
    ("taskmaster", "skills/ultra/references/dispatch-tiers.md"): [
        ("`code-architecture/agents/system-architect.md` and\n`code-architecture/agents/architecture-reviewer.md` — the spec and card phases never\ndispatch them;", "`agents/architecture-reviewer.md` — the spec and card phases never\ndispatch it;")],
    ("overseer", "skills/overseer/references/capability-map.md"): [
        (", skill `plugin-scout`", ""), ("or any `ccm-code`/`ccm-code` plugin skill.", "or one of `ccm-code`'s `laravel-`, `inertia-`, `nextjs-`, `react-native-` and\n`vite-best-practices`; its other skills do not count."), ("(approach-deliberation, build-vs-buy)", "(approach-deliberation, with its build-vs-buy guide)"),
        (" (or `/ccm-code:vercel-skills-scout\n  --full` when ccm-code is installed)", "")],
    ("overseer", "skills/overseer/SKILL.md"): [("Size S, or no taskmaster: cards", "Size S: cards")],
    ("task-runner", "skills/task-execution/references/run-close.md"): [("or no taskmaster index)", "or no card index)"),
        ("Pass `--to` only when git-workflow is 0.13.3 or later (`version` in its\n`.claude-plugin/plugin.json`); with an older one, invoke `/ccm-work:finish`\nwithout it. ", "")],
    ("task-runner", "skills/task-execution/references/run-start.md"): [("taskmaster's writer or, without ccm-work, writes the same file itself,", "the phase-file writer,")],
    ("task-runner", "skills/track-orchestration/SKILL.md"): [("an index from taskmaster before 0.61.0 may", "an older index may")],
    ("taskmaster", "skills/task-cards/references/index-markers.md"): [
        ("`Goal: true (model=auto, effort=xhigh) — requires task-runner ≥0.11.0; older\nrunners fall back to interactive execution` line.", "`Goal: true (model=auto, effort=xhigh)` line."),
        ("`Goal: true (boost=off) — requires task-runner ≥0.32.0; older runners read a lone\nGoal marker as boosted`", "`Goal: true (boost=off)`")],
    ("taskmaster", "skills/ultra/SKILL.md"): [
        (" Hands-off\n  execution needs task-runner ≥0.11.0; older runners fall back to interactive.", ""),
        ("; task-runner ≥0.32.0 reads the\nsuffix; an older runner reads a lone `Goal:` as boosted and overpays, never under-verifies.", "; the runner reads the\nsuffix.")],
    ("design-kit", "skills/system/SKILL.md"): [(" (`ui-ux` is a separate plugin,\ninstalled by name; skipped if not installed.)", "")],
    ("code-architecture", "commands/work.md"): [(" (without ccm-work: the `needs a spec` steps)", ""), (" Without ccm-work, act as spec.", "")],
    ("api-design", "commands/scaffold.md"): [("`backend-engineer`\n   (laravel) if installed", "`ccm-code:backend-engineer`")],
    ("overseer", "skills/overseer/references/dispatch-prompts.md"): [
        ("skill-path.sh task-runner", "skill-path.sh ccm-work"), ("(no taskmaster/task-runner installed", "(no pipeline"), ("up <!-- removed-ok -->\nto database 0.4.2).", "in an\nold release)."), ("\nwithout the boost, taskmaster ≥0.42.1 with task-runner ≥0.32.0)", "\nwithout the boost)"),
        (" On an older pipeline `goal` is the only autonomous\ntoken and the boost cost is a `decisions.md` row.", "")],
    ("task-runner", "skills/task-execution/references/routing.md"): [
        ("`asset`: the card's `<skill>` stamps carry the domain rules.", "`asset`: the card's `<skill>` stamps carry the domain rules.\n"
         "`performance`, `observability`: prime ccm-code's `skills/performance-tuning/SKILL.md` or\n`skills/resilience-design/references/observability-design/guide.md` by absolute path. A performance card returns\n" + MEASURED + ".")],
    ("stack-scan", "skills/vercel-skills-scout/SKILL.md"): [
        ("Or when this marketplace has no plugin covering a need.", "Or which outside tools fit the stack: language servers, MCP servers, Laravel Boost and the like."),
        (" (deliberate divergence from\nthe sibling `plugin-scout` skill's `--yes`)", ""), ("Same rules as the `plugin-scout` skill: read-only,", "Read-only,"),
        ("`/ccm-code:vercel-skills-scout --skills <query>`", "`/ccm-code:vercel-skills-scout <query>`"),
        ("\n## Install\n", "\n## Tools outside skills.sh\n\nAfter the table, read `references/official-complements.md` and `references/outside-tools.md` and print, under\n"
         "`Beyond this marketplace`, each row whose signal is in the project (cite the file and key) and each `core` row. Opt-in\nrows and rows a request earns print only when the user asks. "
         "Every row carries its install command, its licence note\nand its overlap sentence. Print the commands, never run them, and do not make these rows picks below.\n\n## Install\n")],
    ("stack-scan", "skills/vercel-skills-scout/references/mechanics.md"): [
        ("The sibling `plugin-scout` skill auto-installs its tier-1 picks under `--yes` because those\nplugins are curated in this marketplace and baseline-tested. skills.sh", "skills.sh")],
    ("stack-scan", "skills/plugin-scout/references/official-complements.md"): [
        ("- Print the block **after** tier 3, titled `Beyond this marketplace`, once per\n  run. A row prints when its Signal column fires (same evidence rule as tier 1:\n  the file plus the key) or when the Signal is `core`.",
         "- Print the block after the skills table, titled `Beyond this marketplace`, once per\n  run. A row prints when its Signal column fires (cite the file plus the key) or\n  when the Signal is `core`. An opt-in row prints only when the user asks."),
        (" — this scout installs\n  `cc-plugins-marketplace` plugins only, and `--yes` never touches this block.\n  The form", ". The form"),
        ("this scout recommends marketplace plugins only; nothing here", "nothing here"), ("duplicate `code-review`;", "duplicate `ccm-code`;"),
        ("ships only `scripts/plan-audit.sh`", "ships only `parts/devops/scripts/plan-audit.sh`"),
        ("`ccm-work` is a markdown map", "`ccm-work:brain` is a markdown map"), ("`ccm-work` + `ccm-work`\n  + `ccm-work`;", "`ccm-work`;"),
        (" Pick\n  one: both are named `code-review`, and Claude Code runs the hooks of only the one\n  that loads first. The other's `hooks.json` hooks do not run and its hooks module does\n  not load; `/plugin` says so from 2.1.296. When ours is the one left out, the user\n"
         "  loses the review offer after code edits, the review-debt nudge before a commit or\n  merge, and the write-time comment guard that refuses commented-out code.", " Pick\n  one."),
        (", and\n`references/signals.md` routes their keys here.", "."), ("; `signals.md` routes them to\n`ccm-code:api-docs-first`", "; use\n`ccm-code:api-docs-first`")],
    ("stack-scan", "skills/plugin-scout/references/outside-tools.md"): [
        ("follows the tier-1 evidence\n  rule (the file plus the key)", "needs evidence\n  (the file plus the key)"), (" — not under `--yes`, not under `--full`", "")],
    ("code-review", "skills/comment-discipline/references/enforcement.md"): [("(after: README, Interpreter writes)", "(after: `hook-limits.md`, Interpreter writes)"),
        ("The plugin README has the\n  thresholds", "`hook-limits.md` has the\n  thresholds")],
    ("design-kit", "scripts/dk-usage.sh"): [("The last lines are the README's kill trigger", "The last lines are a kill trigger"), ("kill trigger (README, Measured):", "kill trigger:")],
    ("craft-layer", "skills/creative-direction/references/ambition-tiers.md"): [("the gap the README names: commissioned", "this gap: commissioned")],
    ("database", "skills/sql-best-practices/SKILL.md"): [("MariaDB → mariadb-best-practices; slow-query profiling", "Slow-query profiling"), ("then this skill, plus mariadb-best-practices for MariaDB)", "then this skill, plus its MariaDB guide)")],
    ("taskmaster", "scripts/card-shape-lint.sh"): [(" since taskmaster 0.45.0", "")],
    ("git-workflow", "skills/branch-completion/references/marketplace-scratch.tsv"): [("the repo-wide sentinel before taskmaster 0.56.0;", "the old repo-wide sentinel;")],
    ("task-runner", "skills/task-execution/references/range-verification.md"): [("`<task-runner root>/scripts/`", "`<plugin root>/parts/task-runner/scripts/`"), ("bash <task-runner root>/scripts/", "bash <plugin root>/parts/task-runner/scripts/")],
    ("code-review", "skills/code-smells/SKILL.md"): [("skill in\n  code-architecture owns", "skill in\n  ccm-work owns"), ("skill in code-architecture owns", "skill in ccm-work owns"), ("code-architecture skills; security-relevant", "ccm-work skills; security-relevant")],
    ("code-review", "skills/reuse-hygiene/SKILL.md"): [("speculative generality is `code-architecture`\n", "speculative generality is `ccm-work`'s\n"), ("is `code-architecture` plan-before-code", "is `ccm-work`'s plan-before-code")],
    ("code-review", "skills/comment-discipline/SKILL.md"): [("extraction are `code-architecture`,", "extraction are `ccm-work`'s,")],
    ("code-architecture", "skills/work-verification/SKILL.md"): [("`plugins/candor/hooks/gate.sh`", "`parts/candor/hooks/gate.sh`")],
    ("task-runner", "skills/verification-panels/references/dispatch-tier.md"): [("`taskmaster`, `task-runner` and `craft-layer` install independently, declare no\ndependencies on each other, and share", "The boosts of `ccm-work` and `ccm-design` install independently, declare no\ndependencies on each other, and share")],
    ("resilience", "skills/performance-tuning/SKILL.md"): [
        ("`ccm-work:task-executor`, the worker that measures\n  before and after; this skill", "`ccm-work:task-executor` if installed, else inline. Give it this skill's absolute\n  path and ask for " + MEASURED + "; this skill")],
    ("craft-layer", "commands/audit.md"): [
        ("Findings owned by a delegate go to that\n    delegate's worker (`ccm-design:a11y-engineer`, `ccm-work:task-executor`).", "Accessibility findings go to\n    `ccm-design:a11y-engineer`; performance findings to `ccm-work:task-executor` when installed, else inline, with the absolute path of\n"
         "    ccm-code's `performance-tuning` skill and a request for " + MEASURED + ".")],
    ("code-architecture", "skills/system-design/SKILL.md"): [
        ("boundary move, one schema change, one integration swap per step.", "boundary move, one schema change, one integration swap per step.\n\n"
         "When a service or data boundary moves (a service added, split or merged; a store, table, queue or topic changing\nowner), offer a decision record: `plan-before-code` § Decision records.")],
    ("resilience", "commands/review.md"): [
        ("grouped by\n   rubric: observability findings → `ccm-work:task-executor`, performance\n   findings → `ccm-work:task-executor`, everything else →\n   `ccm-work:task-executor` if installed → inline.",
         "grouped by\n   rubric: `ccm-work:task-executor` if installed → inline. Give each group the absolute path of its rubric,\n   observability's being `" + ROOT_VAR + "/skills/resilience-design/references/observability-design/guide.md`, and ask\n   the performance group for " + MEASURED + "."),
        ("| observability | `observability-design` |", "| observability | `resilience-design`, its `references/observability-design/guide.md` |"),
        ("| events | `event-driven` |", "| events | `resilience-design`, its `references/event-driven/guide.md` |"),
        ("load that one skill from this plugin and nothing\n   else.", "load that one skill from this plugin and nothing\n   else; for a rubric that is a guide, Read `" + ROOT_VAR + "/skills/resilience-design/references/<guide>/guide.md`."),
        ("load\n   `observability-design`;", "add\n   the `observability-design` guide;"), ("load\n   `event-driven`. Name", "add\n   the `event-driven` guide. Name")],
    ("code-review", "commands/review.md"): [("`/resilience:*`", "`/ccm-code:resilience-review`"),
        ("observability-design for a log, metric, trace or health check,", "resilience-design's observability-design guide for a log, metric, trace or health check,"),
        ("names code-architecture when", "names ccm-work when"),
        ("event-driven for a broker, queue consumer or event schema;", "resilience-design's event-driven guide for a broker, queue consumer or event schema (`" + ROOT_VAR + "/skills/resilience-design/references/<guide>/guide.md`);")],
    ("database", "agents/database-engineer.md"): [("dialect's skill (`mariadb-best-practices`)", "dialect's guide (`" + ROOT_VAR + "/skills/sql-best-practices/references/mariadb-best-practices/guide.md`)")],
    ("craft-layer", "skills/asset-sourcing/references/component-sourcing.md"): [
        ("property of the installed plugin set, discoverable at\n`ccm-design:<registry>-best-practices` (shadcn: `ccm-design:shadcn-best-practices`), and each such skill owns its\nown conventions.",
         "property of this plugin: `ccm-design:shadcn-best-practices`, `ccm-design:reui-best-practices` and the guides in\n`ccm-design:component-libraries`, each owning its own conventions.")],
    ("ui-ux", "agents/ui-ux-reviewer.md"): [
        ("(this plugin's own: the three above). For another plugin's skill (the `ui-libraries:` ones in\nstep 1), Glob `*/*/skills/<name>/SKILL.md`", "(this plugin's own), or `" + ROOT_VAR + "/skills/component-libraries/references/<name>/guide.md` for the library\nguides of step 1. For another plugin's skill, Glob `*/*/skills/<name>/SKILL.md`"),
        ("ReUI, Aceternity and Astryx → their `ui-libraries:` skills; a library with no sibling skill →", "ReUI → `ccm-design:reui-best-practices`; Aceternity and Astryx → the guides `aceternity-best-practices` and\n   `astryx-best-practices` of `ccm-design:component-libraries`; any other library →")],
    ("ui-ux", "agents/ui-ux-engineer.md"): [("The other library skills\n(`ui-libraries:` aceternity, reui, astryx, primereact) are injected", "`reui-best-practices` and the\naceternity, astryx and primereact guides of `ccm-design:component-libraries` are injected")],
    ("ui-libraries", "skills/component-libraries/references/library-map.md"): [
        ("## PrimeReact 11 — now a sibling skill", "## PrimeReact 11"), ("sibling skill `", "here, `"), ("PrimeReact has its own skill in this plugin,", "PrimeReact has its own guide in this skill,"),
        ("sibling skills in this plugin, `reui", "the skill `reui")],
    ("stack-scan", "skills/package-hygiene/SKILL.md"): [("Add-at-all is build-vs-buy;", "Add-at-all is approach-deliberation;")],
    ("devops", "skills/devops-practices/SKILL.md"): [("belongs to resilience.", "belongs to resilience-design.")],
    ("task-runner", "skills/delegation-contracts/SKILL.md"): [
        ("plugins/*/skills/<name>/SKILL.md` (dev). On miss:\n   skip, never error.", "plugins/*/skills/<name>/SKILL.md` (dev). A name marked\n   `(X guide)`, or a miss, is the file `skills/*/references/X/guide.md` in the same places. On miss:\n   skip, never error.")],
    ("code-review", "hooks/review-debt.sh"): [("*reviewer|security:*|code-review:*)", "*reviewer|ccm-code:security-engineer|ccm-code:analyzer-expert)")],
    ("task-runner", "skills/task-execution/references/reviewer-routing.md"): [("`code-review.code-reviewer`", "`ccm-code.code-reviewer`"),
        (" (ui-ux ≥0.26.3, web-dev ≥0.9.3); prime it", "; prime it"), (" (taskmaster 0.63.0 cards)", ""), ("falling back to `code-reviewer`, or an older install.", "falling back to `code-reviewer`.")],
    ("candor", "hooks/activate.sh"): [('skill="$root/skills/', 'skill="$root/../../skills/')],
    ("candor", "hooks/mode.sh"): [("the candor /config option", "the ccm-guard /config option"), ('skill="$root/skills/', 'skill="$root/../../skills/')],
    ("candor", "scripts/level.sh"): [('/../.." && pwd -P)', '/../../../.." && pwd -P)'), ('= candor ] &&', '= ccm-guard ] &&'), ('host_id="candor@', 'host_id="ccm-guard@')],
    ("taskmaster", "scripts/skills-stamp-lint.sh"): [
        ('|| return 1\n  if [ "$' + '{r##*/}" = taskmaster ]; then', '|| return 1\n  r=$' + '{r%/parts/*}\n  if [ "$' + '{r##*/}" = ccm-work ]; then')],
    ("taskmaster", "scripts/preview.sh"): [('serve="$(cd "$(dirname "$0")/.." && pwd)/skills/', 'serve="$(cd "$(dirname "$0")/../../.." && pwd)/skills/')],
    ("taskmaster", "scripts/preview-check.sh"): [('(assets / "skills"', '(assets.parents[1] / "skills"')],
    ("taskmaster", "hooks/lint-on-write.sh"): [("task-runner, candor and overseer read only that form", "ccm-work and ccm-guard read only that form"), ("$plugin/skills/", "$plugin/../../skills/")],
    ("task-runner", "hooks/brief-check.sh"): [("($root/skills/", "($root/../../skills/")],
    ("task-runner", "scripts/register-run.sh"): [("%s: candor is not enabled here", "%s: ccm-guard is not enabled here"), ('.n == "candor"', '.n == "ccm-guard"'), ('.n == "task-runner"', '.n == "ccm-work"'),
        ('"$here/../../candor/hooks/gate.sh"', '"$here/../../../../ccm-guard/parts/candor/hooks/gate.sh"'), ("on candor@inline", "on ccm-guard@inline")],
    ("craft-layer", "hooks/look-first.sh"): [("$plugin/skills/", "$plugin/../../skills/")],
    ("craft-layer", "hooks/render-nudge.sh"): [("$plugin/skills/", "$plugin/../../skills/")],
    ("craft-layer", "template/craft-gates/divergence.mjs"): [
        ("const root = process.env.CLAUDE_PLUGIN_ROOT", "const root = (process.env.CLAUDE_PLUGIN_ROOT ?? '').replace(/\\/parts\\/[^/]+\\/?$/, '')")],
    ("skill-router", "hooks/plugins-dir.sh"): [
        ('  self=$(basename "$CLAUDE_PLUGIN_ROOT" 2>/dev/null) || return 0', '  local top=$' + '{CLAUDE_PLUGIN_ROOT%/parts/*}\n  self=$(basename "$top" 2>/dev/null) || return 0'),
        ('$(dirname "$CLAUDE_PLUGIN_ROOT" 2>/dev/null)', '$(dirname "$top" 2>/dev/null)')],
    ("session-hud", "hooks/hud.tsx"): [("plugins/session-hud-root", "plugins/ccm-guard-hud-root"),
        ("held?.trim() !== $.plugin.root", "held?.trim() !== " + "`$" + "{$.plugin.root}/parts/session-hud`"), ("$" + "{$.plugin.root}\\n", "$" + "{$.plugin.root}/parts/session-hud\\n"),
        ("import { hudView } from './hud-view'\n", "import { hudView } from './hud-view'\nimport { promptPatterns } from '../../secret-scanning/hooks/redact'\n"),
        ("  on('session.start', async ($, e, next) => {\n", "  on('session.start', async ($, e, next) => {\n    await promptPatterns($, options).catch(() => null)\n\n")],
    ("secret-scanning", "hooks/scan.sh"): [("attached file secret-scanning masked", "attached file ccm-guard masked")],
    ("secret-scanning", "hooks/redact.ts"): [("unmasked; secret-scanning then flags", "unmasked; ccm-guard then flags"),  # one session.start handler per plugin: the HUD's calls the prompt guard's
        ("async function promptPatterns(", "export async function promptPatterns("),
        ("  // prompt-coach finds this hook in its session.start trace to tell whether a prompt is masked before its judge reads it.\n"
         "  on('session.start', async ($, e, next) => {\n    await promptPatterns($, options)\n\n    return next(e)\n  }).catch(($, e, next) => next(e))\n\n", "")],
    ("task-runner", "hooks/board.ts"): [("plugin: 'task-runner'", "plugin: 'ccm-work'")],
    ("task-runner", "types/index.d.ts"): [("'task-runner': {", "'ccm-work': {")],
    ("session-hud", "settings.json"): [("plugins/session-hud-root", "plugins/ccm-guard-hud-root")],
    ("overseer", "scripts/program.sh"): [("the pipeline commands (taskmaster, task-runner, craft)", "the pipeline commands (ccm-work, ccm-design)"), ("— taskmaster, task-runner and craft commands are", "— ccm-work and ccm-design commands are"), (" (taskmaster ≥0.42.1, task-runner ≥0.32.0); on an older pipeline record in decisions.md that autonomy bought the code red-team", ""), (" (taskmaster ≥0.42.1).", "."),
        ('"/$plugin/[^/ ]+/skills/$skill/SKILL\\.md$"', f'"/({"|".join([*GROUPS, *NEW_OF])})/([^/ .][^/ ]*/)?skills/($skill/SKILL|[a-z0-9-]+/references/$skill/guide)\\.md$"'),
        ("# pins_in <files...>: every existing …/SKILL.md path in the files;", "# pins_in <files...>: every existing …/SKILL.md or …/references/<skill>/guide.md path in the files;"),
        ("    { grep -oE '/[^ ", "    { grep -oE '/[^ `\"'\"'\"'<>)]*/skills/[a-z0-9-]+/references/[a-z0-9-]+/guide\\.md' \"$f\"; grep -oE '/[^`\"'\"'\"'<>):]*/skills/[a-z0-9-]+/references/[a-z0-9-]+/guide\\.md' \"$f\"; grep -oE '/[^ "),
        ('ls -d "$HOME"/.claude/plugins/cache/*/"$1"/*/skills/$sk/SKILL.md >/dev/null 2>&1 || return 1', 'ls -d "$HOME"/.claude/plugins/cache/*/"$1"/*/skills/$sk/SKILL.md "$HOME"/.claude/plugins/cache/*/"$1"/*/skills/*/references/$sk/guide.md 2>/dev/null | grep -q . || return 1'), ("plugin_installed laravel", "plugin_installed ccm-code"), ("plugin_installed web-dev", "plugin_installed ccm-code"),
        ("/(laravel|web-dev)/[^/ ]+/skills/[A-Za-z0-9_-]+/", "/(ccm-code|laravel|web-dev)/([^/ .][^/ ]*/)?skills/(laravel|inertia|nextjs|react-native|vite)-best-practices/"),
        # A program begun on the old plugins: its scan lists none of the four and its prompts pin the old folders, and both still count.
        ('printf \'%s\\n\' "$avail" | grep -qx unknown; } && return 0', 'printf \'%s\\n\' "$avail" | grep -qx unknown || ! printf \'%s\\n\' "$avail" | grep -q "^ccm-"; } && return 0'),
        ("never pinned: $(comm -23 <(printf '%s\\n' \"$avail\") <(printf '%s\\n' \"$used\") | tr '\\n' ' ')\"",
         "never pinned: $(comm -23 <(printf '%s\\n' \"$avail\") <(printf '%s\\n' \"$used\") | tr '\\n' ' ')· skills pinned: $(cat \"$dir\"/milestones/*/dispatch/*.md \"$dir\"/milestones/*/brief.md 2>/dev/null"
         " | grep -oE '/skills/[a-z0-9-]+/(SKILL|references/[a-z0-9-]+/guide)\\.md' | sed -E 's#^/skills/##; s#/SKILL\\.md$##; s#^.*/references/([a-z0-9-]+)/guide\\.md$#\\1#' | sort -u | tr '\\n' ' ')\""),
        ('skill-path.sh" task-runner delegation', 'skill-path.sh" ccm-work delegation')],
}


def router_columns(text):
    """rules.tsv names the skill and its plugin in separate columns; a folded skill keeps its name, which the hooks resolve to its guide."""
    out = []
    for line in text.split("\n"):
        cols = line.split("\t")
        if not line.startswith("#") and len(cols) >= 5 and cols[3] in NEW_OF:
            cols[3] = NEW_OF[cols[3]]
            line = "\t".join(cols)
        out.append(line)
    return "\n".join(out)


def primed(text):
    return re.sub(rf"\badd ([a-z0-9-]+) ({ALT})\b", lambda m: f"add {m.group(1)} {NEW_OF[m.group(2)]}", text)


def capability_map(text):
    def names(m):
        return ",".join(dict.fromkeys(NEW_OF.get(n, n) for n in m.group(2).split(",")))
    return re.sub(r"(?m)^((?:MAP=')?[a-z]+\|)([a-z,-]+)(?=\|)", lambda m: m.group(1) + names(m), text)


def with_steps(old, rel, text):
    """A folded skill whose own command is dropped takes the command's steps, under a heading that keeps other readers out."""
    for (plugin, command), (skill, when, changes) in STEPS.items():
        if (plugin, f"skills/{skill}/SKILL.md") != (old, rel):
            continue
        source = f"commands/{command}.md"
        body = re.sub(r"\A---\n.*?\n---\n+", "", (SRC / old / source).read_text(), count=1, flags=re.S)
        for old_text, new_text in changes:
            body = replace_required(body, old_text, new_text, f"{old}/{source}")
        if "$ARGUMENTS" in body:
            fail(f"{old}/{source}: $ARGUMENTS means nothing in a guide")
        text = f"{text.rstrip()}\n\n## {when}\n\nOnly then: a worker, a card or a review that reads this guide for its rules skips this section.\n\n{body}"
    return text


def files_of(old, tests):
    for f in sorted((SRC / old).rglob("*")):
        rel = f.relative_to(SRC / old).as_posix()
        top = rel.split("/")[0]
        if not f.is_file() or "__pycache__" in rel or "/.claude" in rel or "/evals/" in rel:
            continue
        if "__tests__" in rel or top == "tests":
            if not tests or (old, rel) in LENT_TESTS:
                continue
        elif top in SKIP_TOP or (old, rel) in DROPPED_FILES or (old, rel) in LENT:
            continue
        if rel != "hooks/hooks.json":
            yield f, rel


def set_description(text, value, where):
    m = re.search(r"(?m)^description: (.*)$", text) or fail(f"{where}: no one-line description")
    return text[:m.start(1)] + value + text[m.end(1):]


def lane_row(line):
    """A row yields to others, never to itself."""
    cols = line.split("\t")
    if len(cols) > 5:
        cols[-1] = ",".join(x for x in cols[-1].split(",") if x != cols[0]) or "-"
    return "\t".join(cols)


def build_plugin(new, olds, out, tests):
    plugin = out / new
    hooks, options, modules, guides = {}, {}, [], {}
    for old in olds:
        for f, rel in files_of(old, tests):
            new_rel = "settings.json" if (old, rel) == ("session-hud", "settings.json") else map_rel(old, rel)
            if new_rel is None:
                continue
            to = plugin / new_rel
            if to.exists():
                fail(f"{new}/{new_rel} is written twice (second: {old}/{rel})")
            to.parent.mkdir(parents=True, exist_ok=True)
            if f.suffix not in TEXT or "/vendor/" in "/" + rel or rel.endswith(".min.js"):
                shutil.copyfile(f, to)
            else:
                source = f.read_text()
                if rel == "lane.tsv":  # its comments speak to this repository's checks, and a row of an entry the four leave out would speak for another one
                    source = "\n".join(x for x in source.split("\n") if not x.startswith("#") and ":" in DROPPED.get((old, x.split("\t")[0].split(":")[-1]), ":"))
                text = rewrite(old, rel, new_rel, with_steps(old, rel, source))
                if (old, rel) == ("skill-router", "rules.tsv"):
                    text = router_columns(text)
                if (old, rel) in {("skill-router", "hooks/prime.sh"), ("skill-router", "hooks/subagent-skills.sh")}:
                    text = primed(text)
                if rel == "lane.tsv":
                    text = "\n".join(lane_row(x) for x in text.split("\n") if (old, f"hooks/{x.split(chr(9))[0].split(':')[-1]}.sh") not in LENT)
                if (old, rel) == ("overseer", "scripts/capability-scan.sh"):
                    text = capability_map(text)
                if new_rel.endswith("/guide.md"):
                    text = re.sub(r"\A---\n.*?\n---\n+", "", text, count=1, flags=re.S)
                    if ROOT_VAR in text:
                        text = f"{NO_VARIABLES}\n\n{text}"
                    skill = rel.split("/")[1]
                    guides.setdefault(FOLDED[(old, skill)][0], []).append((FOLDED[(old, skill)][1], skill))
                to.write_text(text)
            shutil.copymode(f, to)
        manifest = json.loads((SRC / old / ".claude-plugin/plugin.json").read_text())
        for key, value in manifest.get("userConfig", {}).items():
            options.setdefault(key, json.loads(rewrite(old, "plugin.json", "plugin.json", json.dumps(value, ensure_ascii=False))))
        part_hooks(old, hooks, modules)
    for old, rel in BORROWED.get(new, []):
        to = plugin / "parts" / old / rel
        put(to, rewrite(old, rel, f"parts/{old}/{rel}", (SRC / old / rel).read_text()))
        shutil.copymode(SRC / old / rel, to)
        part_hooks(old, hooks, modules, only=rel)
        name = Path(rel).stem
        row = next(x for x in (SRC / old / "lane.tsv").read_text().split("\n") if x.startswith(f"{old}:{name}\t"))
        put(plugin / "parts" / old / "lane.tsv", rewrite(old, "lane.tsv", f"parts/{old}/lane.tsv", row).replace(f"{NEW_OF[old]}:{name}", f"{new}:{name}", 1) + "\n")
        if tests:
            check = f"scripts/__tests__/{name}.test.sh"
            put(plugin / "parts" / old / check, rewrite(old, check, f"parts/{old}/{check}", (SRC / old / check).read_text()))
    for key in options:  # the parts that read the switch, not only those that declare it
        reads = re.compile(rf"\b{key.upper()}\b")
        parts = [old for old in olds if any(reads.search(code_of(f)) for f in (SRC / old / "hooks").glob("*") if f.suffix in TEXT - {".json", ".md"})]
        if len(parts) > 1:
            options[key]["description"] += f" Here it covers these parts: {', '.join(parts)}."
    for host, rows in guides.items():
        path = plugin / f"skills/{host}/SKILL.md"
        text = path.read_text().rstrip("\n")
        text = set_description(text, DESCRIPTIONS[host], host)
        table = "".join(f"| {when} | `references/{skill}/guide.md` |\n" for when, skill in rows)
        head, body = re.match(r"(\A---\n.*?\n---\n)\n*(.*)\Z", text, re.S).groups()
        path.write_text(f"{head}\n## Guides in this skill\n\n{GUIDE_LEAD}\n\n| When | Guide |\n|---|---|\n{table}\n{body}\n")
    config = {"hooks": hooks}
    if modules:
        config = {"modules": ["./mods.ts"], "hooks": hooks}
        calls = "\n".join(f"  {name}(on, options)" for name, _ in modules)
        imports = "\n".join(f"import {{ register as {name} }} from '{path}'" for name, path in modules)
        put(plugin / "hooks/mods.ts", f"import type {{ On, PluginOptions }} from 'claude-code'\n\n{imports}\n\n"
            f"export function register(on: On, options: PluginOptions) {{\n{calls}\n}}\n")
    put(plugin / "hooks/hooks.json", config)
    manifest = {"name": new, "version": VERSION, "description": ABOUT[new], "author": {"name": "Ivan-WG", "email": "public@galayko.com"},
                "keywords": KEYWORDS[new]}
    if "task-runner" in olds:
        manifest["types"] = "./parts/task-runner/types/index.d.ts"
    if options:
        manifest["userConfig"] = dict(sorted(options.items()))
    put(plugin / ".claude-plugin/plugin.json", manifest)
    for (old, heading), path in README_FILES.items():
        if old in olds:
            put(plugin / path, readme_part(old, heading))
    return lambda: put(plugin / "README.md", readme(new, olds, plugin))


def old_view(old, plugin):
    """For --tests only: the folder names the old harnesses read, as links inside parts/<old>, and plugins/<old> beside the new plugins."""
    part = plugin / "parts" / old
    for kind, pattern in (("skills", "skills/*"), ("commands", "commands/*.md"), ("agents", "agents/*.md")):
        for f in sorted((SRC / old).glob(pattern)):
            rel = f.relative_to(SRC / old).as_posix()
            mapped = map_rel(old, rel)
            if mapped:
                (part / kind).mkdir(parents=True, exist_ok=True)
                (part / rel).symlink_to(plugin / mapped)
    if (SRC / old / "hooks/hooks.json").exists():
        put(part / "hooks/hooks.json", rewrite(old, "hooks/hooks.json", "hooks/hooks.json", (SRC / old / "hooks/hooks.json").read_text()))
    (plugin.parent / "plugins").mkdir(exist_ok=True)
    (plugin.parent / "plugins" / old).symlink_to(part)
    for name, to in (("plugins", plugin.parent / "plugins"), ("templates", ROOT / "templates"), ("scripts", ROOT / "scripts")):
        if not (plugin / name).exists():
            (plugin / name).symlink_to(to)


def part_hooks(old, hooks, modules, only=None):
    """The hooks of a part, without the ones it lends; only: just that script's, for the set that borrows it."""
    source = SRC / old / "hooks/hooks.json"
    if not source.exists():
        return
    config = json.loads(source.read_text())
    for path in () if only else config.get("modules", []):
        modules.append(("".join(w.capitalize() for w in old.split("-")).replace(old[0].upper(), old[0], 1), f"../parts/{old}/hooks/{path[2:].rsplit('.', 1)[0]}"))
    var = "$" + "{CLAUDE_PLUGIN_ROOT}"
    for event, groups in config.get("hooks", {}).items():
        for group in groups:
            group = json.loads(json.dumps(group))
            group["hooks"] = [h for h in group["hooks"] if (only in h.get("command", "") if only else not any(o == old and r in h.get("command", "") for o, r in LENT))]
            if not group["hooks"]:
                continue
            if "matcher" in group:
                group["matcher"] = re.sub(rf"\b({ALT}):", lambda m: NEW_OF[m.group(1)] + ":", group["matcher"])
            for hook in group["hooks"]:
                if "command" not in hook or var not in hook["command"]:
                    fail(f"{old}: a hook with no {var} command")
                hook["command"] = f'CLAUDE_PLUGIN_ROOT="{var}/parts/{old}" ' + hook["command"].replace(var, f"{var}/parts/{old}")
            hooks.setdefault(event, []).append(group)


def put(path, content):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(content if isinstance(content, str) else json.dumps(content, indent=2, ensure_ascii=False) + "\n")


def described(path):
    m = re.search(r"(?m)^description: *(.*)$", path.read_text())
    first = re.split(r"(?<=[a-z)])\. |; | — ", m.group(1).strip("\"'") if m else "")[0]
    return first.replace("|", "\\|").rstrip(".")


# Parts of an old README that shipped files send a reader to: into the new README, or into a reference of their own.
README_PARTS = {"ccm-design": [("design-kit", "## Snapshots and review"), ("craft-layer", "### Award-grade scoring")]}
README_FILES = {("code-review", "## Comment discipline"): "skills/comment-discipline/references/hook-limits.md"}
README_POINTER = re.compile(r"""README(?:'s)?,?\s+(?:\\?"([^"\\]+)\\?"|\*([^*]+)\*|([A-Z][a-z]\w*(?:\s\w+){0,3})(?=\)))""")


def readme_part(old, heading):
    """The section under heading in an old README, down to the next heading of its level; a # line inside a code fence is no heading."""
    level, out, fence = len(heading) - len(heading.lstrip("#")), [], False
    for line in (SRC / old / "README.md").read_text().split("\n"):
        fence ^= line.startswith("```")
        depth = 0 if fence else len(line) - len(line.lstrip("#"))
        if out and 0 < depth <= level:
            break
        if out or line.startswith(heading):
            out.append(line)
    if not out:
        fail(f"{old}/README.md: no section {heading!r}")
    out[0] = "## " + heading.lstrip("# ")
    out = [re.sub(r" \(CHANGELOG [\d.]+\)|; the CHANGELOG's [\d.]+ entry has the numbers|, and this README omitted it until [\d.]+", "", line) for line in out]
    return rewrite(old, "README.md", "README.md", "\n".join(out).rstrip() + "\n")


def code_of(path):
    """A script without its comment lines, each kept as an empty one."""
    return "\n".join("" if re.match(r"\s*(#|//|\*|/\*)", line) else line for line in path.read_text().split("\n"))


def option_rows(options):
    for key, spec in options.items():
        named = re.search(r"\(([A-Z][A-Z0-9_]+)\)", spec["title"])
        default = ("on" if spec["default"] else "off") if isinstance(spec["default"], bool) else spec["default"]
        what = re.sub(r" ?(The environment variable [A-Z_]+ overrides this[.;]?|Set in the shell, [^.]*\.)", "", spec["description"]).replace("|", "\\|")
        yield f"| `{key}` | `{named.group(1) if named else key.upper()}` | `{default}` | {what.strip()} |"


# Claude Code's own commands (code.claude.com/docs/en/commands, 2026-12-25) that share a name with one of ours.
HOST_COMMANDS = set("artifacts code-review debug design init motion plan resume review run security-review slides status theme verify".split())
GUIDE_EXAMPLE = {"ccm-work": "/ccm-work:low-cognitive-load YAGNI audit of app/Services", "ccm-code": "/ccm-code:security-review GDPR check of the export job",
                 "ccm-design": "/ccm-design:component-libraries MUI review of src/components"}
MORE_COMMANDS = {"ccm-work": [("/task-board", "Show or hide the pane with milestones, cards and what waits on you")], "ccm-guard": [("/hud", "Show or hide the session HUD pane: context, rate limits, cost")]}
# Switches a script reads from the environment alone.
MORE_OPTIONS = {
    "ccm-work": [("CLAUDE_AI_TRAILER", "unset", "`allow` lets a commit or PR carry a Claude trailer.")],
    "ccm-guard": [("CC_COVERAGE_GATE", "block", "Stop-gate clause for a reply that claims a whole set was read when part was never opened: block, warn or off.")],
}
# What can hold a tool call or a turn, and its switch. A build check compares the scripts named here with those that can decide.
STOPS = {
    "ccm-work": [
        ("testing/hooks/protect-tests.sh", "refused", "A new skip or only marker in a test file with no reason, or a write that removes every test", "cc_protect_tests"),
        ("git-workflow/hooks/no-ai-trailer.sh", "refused", "A commit, tag or PR text with a Claude trailer", "CLAUDE_AI_TRAILER=allow"),
        ("taskmaster/hooks/shape-guard.sh", "refused", "A project write while `/ccm-work:brainstorm` is still settling the design", "ends with the brainstorm"),
        ("taskmaster/hooks/lint-on-write.sh", "sent back", "A spec, card or card index that fails its lint", "cc_taskmaster_lint"),
        ("overseer/hooks/model-gate.sh", "refused", "In an open program, a dispatch that would run on another model than its file names", "ends with the program"),
        ("taskmaster/hooks/intake.sh", "once a session", "On a build or redesign request, a first question batch that asks only technical picks", "cc_intake"),
        ("task-runner/hooks/dispatch-check.sh", "once a session", "A design, visual or copy subagent prompt with gaps", "cc_dispatch_lint"),
        ("ultra-deep-research/hooks/verify-return.sh", "twice an agent", "A research agent's report that cites a page it never opened", "none"),
        ("git-workflow/hooks/merge-checks.sh", "asks", "`gh pr merge` while a check is pending or failing", "cc_merge_checks"),
        ("taskmaster/hooks/preview-guard.sh", "asks", "Publishing a local mockup page as a remote artifact", "cc_preview_guard"),
        ("taskmaster/hooks/clarify-gate.sh", "refused", "A write to a project file before you have answered a question about the request, or said there is nothing to ask", "cc_clarify_gate"),
    ],
    "ccm-code": [
        ("code-review/hooks/scan.sh", "refused", "A comment that restates the code, commented-out code, or code replaced by a placeholder; twice a file at most", "cc_comment_guard, cc_elision_guard"),
        ("code-review/hooks/density.sh", "refused", "A file with more comment than the ceiling allows; twice a file at most", "cc_comment_guard"),
        ("devops/hooks/workflow-guard.sh", "refused", "A GitHub workflow that hands secrets or a write token to untrusted code", "cc_workflow_guard"),
        ("stack-scan/hooks/install-guard.sh", "refused or asks", "Installing every skill of a third-party pack at once; a plugin install with no scope or `npm audit fix --force` asks", "none"),
        ("web-dev/hooks/expo-prebuild-guard.sh", "asks", "`expo prebuild` that would wipe uncommitted native folders", "none"),
    ],
    "ccm-design": [
        ("ui-ux/hooks/ui-check.sh", "sent back once", "A turn that changed a UI file nobody looked at in a browser", "cc_ui_check"),
        ("craft-layer/hooks/look-first.sh", "once a session", "In a site build, a deploy, CI or schema write before any screenshot was viewed", "cc_look_first"),
        ("ui-libraries/hooks/package-command-guard.sh", "refused", "An `astryx` command that would fetch an unknown package from the registry", "none"),
        ("ui-ux/hooks/preview-guard.sh", "asks", "Publishing a local mockup page as a remote artifact", "cc_preview_guard"),
    ],
    "ccm-updater": [],
    "ccm-guard": [
        ("secret-scanning/hooks/scan.sh", "refused", "A write that carries a secret", "cc_secret_scan"),
        ("secret-scanning/hooks/commit-scan.sh", "refused", "A `git commit` or `git push` whose added lines hold a secret", "cc_secret_commit_scan"),
        ("plugin-updater/hooks/accept-guard.sh", "refused", "`claude plugin install` or `update` with a flag that accepts new commands unread", "none"),
        ("candor/hooks/gate.sh", "sent back once per reason", "A reply that claims work is done with nothing run since the last edit, cites a line that does not exist, gives in to bare pushback, "
         "claims a whole set was read, or leaves a run or a lockfile unfinished", "cc_candor_gate, cc_evidence_gate, cc_lockfile_gate, task_runner_stop_gate, CC_COVERAGE_GATE"),
        ("ask-ledger/hooks/gate.sh", "sent back once per name, once a session for the first reply", "A final reply that does not say what happened to something you named, or that swaps or drops it without your yes; "
         "a first reply to a request that has no `Reading:` line, does not say what is open or asks you nothing", "cc_ask_ledger, cc_ask_ledger_reading"),
        ("candor/hooks/avert.sh", "asks, again after a refusal", "A write, command or dispatch that does less than you asked for a reason you never gave", "cc_avert"),
    ],
}
# The rule all four follow, in each README; which skip words the write block takes is in taskmaster/hooks/clarify-gate.sh.
ASKING = [
    "## Asking first", "",
    "Claude does not decide or assume for you. Every choice that affects you comes to you first: scope, behaviour, design, copy, data, packages, architecture, deletions, skipped checks. "
    "Each question gives two to four options, says what each gains and costs, and marks one as recommended with the reason. No answer means no work on what depends on it.", "",
    "- **With `ccm-work` on, no project file is written until you have answered a question about the request.** A small fix asks you to confirm the reading. Turn it off with `cc_clarify_gate`.",
    '- **To skip the questions for one request,** say so in it: "no questions", "just do it" or "you decide".',
    "- **To hand every choice over,** type a hands-off mode in the request: `--hands-off`, `--run-to-end`, or `goal` as the first word after a command that takes it. "
    "Claude then decides and logs each choice. A mention, an old marker file or a run with nobody there does not switch it on.", ""]
# A set small enough to say itself: this in place of the general notes and the command table.
PLAIN = {"ccm-updater": [
    "## What it does", "",
    "Open a project and it updates the plugins installed there at local scope, whichever marketplace they came from, in the background. The next session loads them and says in one line how many were updated. "
    "`/reload-plugins` loads them sooner.", "",
    "- **Only the project you open, only local scope.** Plugins at user or project scope, and other projects, stay as they are.",
    "- **Install it once, at user scope,** and it covers every project you open: `claude plugin install ccm-updater@cc-plugins-marketplace --scope user` in a terminal. There it does not update itself, for it only touches local scope: turn on auto-update for the marketplace (`/plugin` in a terminal, Marketplaces), or run `claude plugin update ccm-updater@cc-plugins-marketplace`. "
    "Installed at local scope in a project, it covers that project, itself included.",
    "- **Right now:** ask \"update my plugins\", or type `/ccm-updater:update-plugins`. `--dry-run` lists what is behind, `--last` shows the last background run.",
    "- **It never accepts a changed install command.** It names that plugin and leaves it to you.",
    "- A git worktree and a folder inside another repository are skipped: Claude Code would update the main checkout's plugins instead. It needs `python3`.", ""]}
DECIDES = re.compile(r"permissionDecision\\?[\"']?\s*:\s*\\?[\"']?(?:deny|ask|\$d)|decision\\?[\"']?\s*:\s*\\?[\"']?block")


def switches(off):
    return ", ".join(f"`{x}`" if "_" in x else x for x in off.split(", "))


def hint_of(path):
    m = re.search(r"(?m)^argument-hint: *(.*)$", path.read_text().split("\n---", 1)[0])
    hint = (m.group(1).strip().strip("\"'") if m else "").replace("|", "\\|")
    return f"`{hint}`" if hint else ""


def readme(new, olds, plugin):
    hooks = json.loads((plugin / "hooks/hooks.json").read_text())["hooks"]
    options = json.loads((plugin / ".claude-plugin/plugin.json").read_text()).get("userConfig", {})
    lines = [f"# {new}", "", ABOUT[new], "", "## Install", "", "```", f"/plugin install {new} --marketplace galaykos/cc-marketplace", "```", "",
             f"With the marketplace already added: `/plugin install {new}@{MAIN_MARKET}`. Do not keep one of the old plugins listed below enabled beside it: every hook would run twice.", "",
             *([] if new in PLAIN else [
             "On a 200k context window Claude Code keeps every skill's name in view but drops the descriptions of the ones you use least. If a skill you expect does not load, set "
             "`\"skillListingBudgetFraction\": 0.08` in `settings.json` to keep them all, for about 8,000 tokens of context. `/doctor` shows the result.", "",
             "Outside auto mode Claude Code asks before it reads a plugin's guide or reference file, and `claude -p` refuses the read. This rule in `~/.claude/settings.json` allows it:", "",
             "```json", f'{{ "permissions": {{ "allow": ["Read(~/.claude/plugins/cache/{MAIN_MARKET}/**)"] }} }}', "```", ""]),
             "Built by `scripts/build-ccm.py` from: " + ", ".join(olds + [f"one hook of {old}" for old, _ in BORROWED.get(new, [])]) + ". Edit those plugins, or `scripts/ccm-edits/` for a fix only the four get, not this folder.", ""]
    lines += PLAIN.get(new, ASKING)
    commands = sorted(plugin.glob("commands/*.md"))
    lines += [] if new in PLAIN else ["## Commands", "", "| Name | Arguments | What it does |", "|---|---|---|"]
    lines += [f"| `/{new}:{f.stem}` | {hint_of(f)} | {described(f)} |" for f in commands] + [f"| `{name}` |  | {what} |" for name, what in MORE_COMMANDS.get(new, [])] + [""]
    shared = sorted(HOST_COMMANDS & ({f.stem for f in commands} | {f.parent.name for f in plugin.glob("skills/*/SKILL.md")}))
    if shared:
        lines += [f"Claude Code has its own {', '.join(f'`/{x}`' for x in shared)}: type the `{new}:` prefix for the one here.", ""]
    for title, pattern in (("Skills", "skills/*/SKILL.md"), ("Agents", "agents/*.md")):
        rows = sorted(plugin.glob(pattern))
        if rows:
            lines += [f"## {title}", "", "| Name | What it does |", "|---|---|"]
            lines += [f"| `{new}:{f.parent.name if title == 'Skills' else f.stem}` | {described(f)} |" for f in rows] + [""]
        guides = [(skill, host, when) for (old, skill), (host, when) in FOLDED.items() if old in olds]
        if title == "Skills" and guides:
            lines += ["## Guides", "", "These were skills of their own and now open from the skill beside them. Ask in plain words, or name the skill and what you want:",
                      f"`{GUIDE_EXAMPLE[new]}`.", "", "| Guide | Opens from | For |", "|---|---|---|"]
            lines += [f"| {skill} guide | `{new}:{host}` | {when} |" for skill, host, when in guides] + [""]
    count = sum(len(g["hooks"]) for groups in hooks.values() for g in groups)
    lines += ["## Hooks", "", f"{count} hook{'s' * (count != 1)} on {len(hooks)} event{'s' * (len(hooks) != 1)}, in `hooks/hooks.json`. " + ("None can hold a tool call or a turn." if not STOPS[new] else "Most only add a note. These can hold a tool call or a turn:"), "",
              *(["| What | When | Turn it off with |", "|---|---|---|"] if STOPS[new] else []), *(f"| {what} | {how} | {switches(off)} |" for _, how, what, off in STOPS[new]), "", "## Options", "",
              "Set one under `/config`, or with its environment variable, which wins. An option saved for one of the old plugins does not carry over: set it "
              "again here.", "", "| Option | Variable | Default | What it does |", "|---|---|---|---|", *option_rows(options),
              *(f"| (variable only) | `{name}` | `{default}` | {what} |" for name, default, what in MORE_OPTIONS.get(new, [])), ""]
    if "design-kit" in olds:
        lines += ["## Permission rules", "", "Three rules cover design-kit's scripts, wherever the plugin is installed: `Bash(bash */design-kit/*scripts/dk.sh*)` for ordinary use,",
                  "`Bash(python3 */design-kit/*scripts/*)` for films and the two checks `dk` has no verb for, and", "`Bash(node */design-kit/*scripts/motion-check.mjs*)` for motion.", ""]
    return "\n".join(lines + [readme_part(old, heading) for old, heading in README_PARTS.get(new, [])])


# A usage comment ui-ux copied from craft-layer; the path was already wrong there.
STALE_COMMENTS = {("ccm-design", "parts/ui-ux/scripts/contrast.mjs")}
EDITS = ROOT / "scripts/ccm-edits"


def edits_of(path):
    """One scripts/ccm-edits/*.txt file: '@@ <built path>', then blocks of '<old>' or '<old all>', '<new>', '<end>', each marker alone on its line."""
    target, state, found = None, None, []
    for n, line in enumerate(path.read_text().split("\n"), 1):
        if state is None:
            if line.startswith("@@ "):
                target = line[3:].strip()
            elif line in ("<old>", "<old all>") and target:
                state, every, old, new = "old", line == "<old all>", [], []
            elif line and not line.startswith("#"):
                fail(f"{path.name}:{n}: {line[:60]!r} is outside a block")
        elif line == "<new>" and state == "old":
            state = "new"
        elif line == "<end>" and state == "new":
            found.append((n, target, every, "\n".join(old), "\n".join(new)))
            state = None
        else:
            (old if state == "old" else new).append(line)
    if state:
        fail(f"{path.name}: the last block has no <end>")
    return found


def add_files(out, files):
    """Files only the ccm-* plugins have, copied with their mode from scripts/ccm-edits/files/<plugin>/<path>; one that the build already wrote is an edit, not a file."""
    for f in sorted(files.rglob("*")):
        rel = f.relative_to(files)
        if f.is_file() and "__pycache__" not in rel.parts:
            to = out / rel
            if to.exists() or not (out / rel.parts[0]).is_dir():
                fail(f"{f.relative_to(files.parent)}: {'already built, use an edit' if to.exists() else 'no such plugin'}")
            to.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy(f, to)


def apply_edits(out, edits, readme=False):
    """Fixes the ccm-* plugins have and the old ones do not. Each old text must be in the built file exactly once (<old all>: at least once). A plugin's README.md is written last, so its edits wait for the readme pass."""
    bad = []
    for path in sorted(edits.glob("*.txt")):
        for n, target, every, old, new in edits_of(path):
            if (target.count("/") == 1 and target.endswith("/README.md")) != readme:
                continue
            f = out / target
            text = f.read_text() if f.is_file() else ""
            count = text.count(old) if old else 0
            if count == 1 or (every and count):
                f.write_text(text.replace(old, new))
            else:
                bad.append(f"{path.name}:{n}: {target}: the old text is there {count} times: {old[:70]!r}")
    if bad:
        fail(f"{len(bad)} edits do not apply\n" + "\n".join(bad))


def lint(out):
    bad, var = [], "$" + "{CLAUDE_PLUGIN_ROOT}"
    known = {}
    for new in GROUPS:
        p = out / new
        known[new] = ({f.parent.name for f in p.glob("skills/*/SKILL.md")} | {f.stem for f in p.glob("commands/*.md")} | {f.stem for f in p.glob("agents/*.md")})
        known[new] |= {Path(rel).stem for _, rel in BORROWED.get(new, [])}
        for old in GROUPS[new]:
            known[new] |= {n for (o, n), kinds in NAMES.items() if o == old and "hook" in kinds}
    for new in GROUPS:
        for f in sorted((out / new).rglob("*")):
            rel = f.relative_to(out / new).as_posix()
            if not f.is_file() or f.suffix not in TEXT or "/vendor/" in rel or "__tests__" in rel:
                continue
            text = f.read_text()
            for m in re.finditer(rf"(?<![\w.@-])/?({ALT}):[<*]", text) if f.suffix == ".md" else ():
                bad.append(f"{new}/{rel}: old name {m.group(0)}")
            for m in TOKEN.finditer(text):
                if (m.group(2), m.group(3)) in NAMES:
                    bad.append(f"{new}/{rel}: old name {m.group(0)}")
            for m in re.finditer(rf"(?<![\w-])(ccm-(?:{NEWS})):([a-z][a-z0-9-]*)", text):
                if m.group(2) not in known[m.group(1)] and not (f.name == "kinds.tsv" and m.group(2) in FOLDED_NAMES):
                    bad.append(f"{new}/{rel}: {m.group(0)} resolves to nothing")
            for m in re.finditer(re.escape(var) + r"/([\w./-]+)", text):
                path = m.group(1).rstrip("/.,;:")
                if text[m.end():m.end() + 1] in "<*{" and text[m.end():m.end() + 1]:
                    continue
                base = out / new / ("/".join(rel.split("/")[:2]) if rel.startswith("parts/") and f.suffix != ".md" else "")
                if not path.startswith("../..") and not (base / path).exists() and (new, rel) not in STALE_COMMENTS:
                    bad.append(f"{new}/{rel}: {var}/{path} is missing")
            for m in re.finditer(r"(?<![\w/.}<>*@-])parts/[a-z-]+/[\w./@-]*\w", text) if f.suffix == ".md" else ():
                if not any((out / n / m.group(0)).exists() for n in GROUPS):
                    bad.append(f"{new}/{rel}: {m.group(0)} is missing")
            for m in re.finditer(r"<(?:plugin|plugin root|[a-z-]+ root)>/((?:parts|skills|scripts|commands|agents|hooks|template)/[\w./-]*\w)", text) if f.suffix == ".md" else ():
                if not any((out / n / m.group(1)).exists() for n in GROUPS):
                    bad.append(f"{new}/{rel}: {m.group(0)} is missing")
            if "/references/" in rel and f.suffix == ".md" and var in text and not re.search(r"expands\s+no\s+variables|not\s+expanded\s+here", text):
                bad.append(f"{new}/{rel}: is opened with Read and does not say that {var} stays unfilled there")
            skill = out / new / "/".join(rel.split("/")[:2])
            for m in re.finditer(r"(?<![\w/.$}<>*@-])(?:template|hooks|scripts)/[\w./@-]*\.\w+", text) if f.suffix == ".md" else ():
                if "__tests__" not in m.group(0) and not (f.parent / m.group(0)).exists() and not (skill / m.group(0)).exists() \
                        and any((SRC / old / m.group(0)).exists() for old in NEW_OF):
                    bad.append(f"{new}/{rel}: {m.group(0)} moved under parts/")
        sections = " ".join(re.findall(r"(?m)^#+ (.*)$", (out / new / "README.md").read_text()))
        for f in sorted((out / new).rglob("*")):
            if f.is_file() and f.suffix in TEXT and "/vendor/" not in f.as_posix():
                for m in README_POINTER.finditer(f.read_text()):
                    title = " ".join((m.group(1) or m.group(2) or m.group(3)).split())
                    if title not in sections:
                        bad.append(f"{new}/{f.relative_to(out / new).as_posix()}: the README has no section {title!r}")
        for f in sorted((out / new).glob("parts/*/**/*")):
            if f.suffix not in (".sh", ".py", ".ts", ".tsx", ".mjs", ".js") or "/vendor/" in f.as_posix() or "__tests__" in f.as_posix():
                continue
            rel = f.relative_to(out / new).as_posix()
            text = code_of(f)
            for rx, why in ((OWNED, "names an old plugin"), (LABEL, "opens with an old plugin's name"), (OLD_VERSION, "compares an old plugin's version"),
                            (re.compile(rf"\b({ALT}) (?:is )?(?:not )?(?:installed|enabled)\b", re.I), "asks for an old plugin"),
                            (re.compile(r"\b(system-architect|performance-engineer|observability-engineer|plugin-scout)\b"), "is not in the four")):
                if rx is not LABEL or "/hooks/" in rel:
                    bad += [f"{new}/{rel}: {m.group(0)!r} {why}" for m in rx.finditer(text)]
            for m in re.finditer(rf"\b(ccm-(?:{NEWS}))(?:'\"'\"'s|'\\\\''s|'s|:) ((?:parts|skills|commands|agents|scripts|hooks)/[\w./-]*\w)", text):
                if not (out / m.group(1) / m.group(2)).exists():
                    bad.append(f"{new}/{rel}: {m.group(1)} has no {m.group(2)}")
        for f in (out / new).glob("skills/*/SKILL.md"):
            text = f.read_text()
            body = re.sub(r"\A---\n.*?\n---\n", "", text, count=1, flags=re.S)
            head = text[:len(text) - len(body)]
            size = sum(len(x) for x in re.findall(r"(?m)^(?:description|when_to_use): *(.*)$", head))
            if len(body.encode()) > 16000 or size > 500:
                bad.append(f"{new}: {f.parent.name} body {len(body.encode())} B, description {size} characters (limits 16000, 500)")
        both = {f.stem for f in (out / new).glob("commands/*.md")} & {f.parent.name for f in (out / new).glob("skills/*/SKILL.md")}
        bad += [f"{new}: {n} is both a command and a skill" for n in sorted(both)]
        for f in sorted((out / new).rglob("*.md")):
            rel, text = f.relative_to(out / new).as_posix(), f.read_text()
            for m in OLD_SKILL.finditer(text):
                if not (rel.startswith("agents/") and m.group(1)):
                    bad.append(f"{new}/{rel}: {m.group(0)!r} is a guide now, not a skill")
            for m in () if rel.startswith("agents/") else GUIDE_WORD.finditer(text):
                name = m["ticked"] or m["bare"]
                if m["ticked"] or m.group(4) or not (name in PLAIN_ENGLISH or rel.startswith(f"skills/{HOST_OF[name][1]}/")):
                    bad.append(f"{new}/{rel}: {m.group(0)!r} is a guide now, not a skill")
            for rx, why in ((OLD_VERSION, "compares an old plugin's version"), (OLD_CHECK, "asks for an old plugin")):
                bad += [f"{new}/{rel}: {' '.join(m.group(0).split())!r} {why}" for m in rx.finditer(text)]
            bad += [f"{new}/{rel}: {m.group(0)!r} names an old plugin" for m in re.finditer(rf"skill-path\.sh\"?\s+({ALT})\b", text)]
            for m in re.finditer(r"\b(system-architect|performance-engineer|observability-engineer|plugin-scout)\b", text):
                bad.append(f"{new}/{rel}: {m.group(0)} is not in the four")
        decide = {f.relative_to(out / new / "parts").as_posix() for f in (out / new).glob("parts/*/hooks/*.sh") if DECIDES.search(code_of(f)) or "exit 2" in code_of(f) and f.name == "verify-return.sh"}
        told = {script for script, *_ in STOPS[new]}
        bad += [f"{new}: {script} can hold a call or a turn and the README does not say so" for script in sorted(decide - told)]
        bad += [f"{new}: the README says {script} can hold a call or a turn, and it cannot" for script in sorted(told - decide)]
        config = json.loads((out / new / "hooks/hooks.json").read_text())
        for groups in config["hooks"].values():
            for hook in (h for g in groups for h in g["hooks"]):
                script = re.findall(re.escape(var) + r'/([^"]+\.sh)', hook["command"])[-1]
                if not os.access(out / new / script, os.X_OK):
                    bad.append(f"{new}: hook script {script} is missing or not executable")
    return bad


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--out", type=Path, default=ROOT / "dist/ccm")
    ap.add_argument("--tests", action="store_true", help="carry the old plugins' harnesses along, rewritten the same way")
    ap.add_argument("--edits", type=Path, default=EDITS, help="folder with the edit files to apply (default: scripts/ccm-edits)")
    args = ap.parse_args()
    out = args.out.resolve()
    market = out / ".claude-plugin/marketplace.json"
    if out.exists() and any(out.iterdir()) and ((out / ".git").exists() or not market.exists() or json.loads(market.read_text()).get("name") != MARKET):
        fail(f"{out} is not an earlier build; pass an empty --out")
    missing = sorted(p.name for p in SRC.iterdir() if (p / ".claude-plugin/plugin.json").exists() and p.name not in NEW_OF and p.name != "all-plugins")
    if missing:
        fail("no group for: " + ", ".join(missing))
    if out.exists():
        shutil.rmtree(out)
    readmes = [build_plugin(new, olds, out, args.tests) for new, olds in GROUPS.items()]
    put(out / ".claude-plugin/marketplace.json", {
        "name": MARKET, "owner": {"name": "Ivan-WG", "email": "public@galayko.com"},
        "metadata": {"description": "The cc-plugins-marketplace plugins as a few: work, code, design and guard, and an updater.", "version": VERSION},
        "plugins": [{"name": n, "source": f"./{n}", "description": ABOUT[n]} for n in GROUPS]})
    add_files(out, args.edits / "files")
    apply_edits(out, args.edits)
    for write in readmes:  # after the edits, which change the descriptions, hooks and options a README lists
        write()
    apply_edits(out, args.edits, readme=True)
    bad = lint(out)
    if args.tests:
        for new, olds in GROUPS.items():
            for old in olds:
                old_view(old, out / new)
        (out / "templates").symlink_to(ROOT / "templates")
        (out / "scripts").symlink_to(ROOT / "scripts")
    for line in bad:
        print(line, file=sys.stderr)
    if bad:
        sys.exit(f"build-ccm: {len(bad)} problems")
    print(f"built {', '.join(GROUPS)} in {out}")


if __name__ == "__main__":
    main()
