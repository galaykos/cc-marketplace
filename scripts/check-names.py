#!/usr/bin/env python3
# Catches: in the plugins, a path or hook script that resolves to nothing and an old plugin's version or install check; there and in practice.md, ARCHIVE.md, README.md, CLAUDE.md, .claude/ and openai/*.md, a ccm-<x>:<name> ($ in front: a Codex skill in openai/catalog.py) or a README section that does not exist; in every tracked file, an old plugin's command or path used as live and a mention of a deleted build file.
# Misses: such a name or section in any other file (scripts/, tests/, rationale/, a CHANGELOG.md), a section of a README given with its folder, an old name in plain prose ("the taskmaster pipeline"), old-name@marketplace, a deleted file named without its folder, and a file git does not track yet.
import argparse, json, os, re, runpy, subprocess, sys
from pathlib import Path

OLD = {  # old plugin -> its skills, commands, agents and lane hooks and mods at 6179f67c
    "taskmaster": "brainstorm clarify-gate context-scout coverage coverage-check erd experience-walkthrough grill intake preview-guard redteam remind "
                  "shape-guard spec-adversary spec-redteam task task-cards taskmaster ultra verify-teeth visual-decisions",
    "task-runner": "announce behavioral-gate board code-redteam delegation-contracts dispatch-check drift parallel-planning plan run rv-consent spawn-cap "
                   "task-execution task-executor track-orchestration ultra-assess verification-panels",
    "overseer": "announce model-gate overseer resume start status track-read",
    "approaches": "approach-deliberation build-vs-buy compact-recovery compare consult consult-remind consultant opinion-lens opinions pattern "
                  "pattern-selection remind rollout rollout-planning",
    "code-architecture": "architecture-reviewer coding-entry coding-task domain-modeling drift-review low-cognitive-load plan plan-before-code solid "
                         "solid-principles system-architect system-design verify work work-verification yagni yagni-check",
    "git-workflow": "branch-completion clean-gone finish merge-checks no-ai-trailer review-exchange where-we-stand worktree-isolation",
    "debugging": "debug debugger fix-chain probe-guard remind systematic-debugging",
    "testing": "flake-hunt protect-tests tdd test-engineer testing-best-practices",
    "brain": "brain indexer",
    "hindsight": "harvest transcript-miner",
    "ultra-deep-research": "research researcher ultra-deep-research verifier verify-return",
    "code-review": "analyzer-expert analyzer-triage code-reviewer code-smells comment-discipline comment-review density reuse-hygiene review review-debt scan",
    "security": "api-auth data-privacy review security-engineer security-review threat-modeling write-scan",
    "resilience": "concurrency-safety error-handling-design event-driven observability-design observability-engineer performance-engineer "
                  "performance-tuning resilience-design review",
    "api-design": "api-design api-docs-first check drift remind review scaffold",
    "database": "database-engineer guard mariadb-best-practices sql-best-practices",
    "devops": "compose-init devops-engineer devops-practices devops-reviewer docker-best-practices init review workflow-guard",
    "laravel": "backend-engineer inertia-best-practices laravel-best-practices",
    "web-dev": "expo-prebuild-guard frontend-reviewer nextjs-best-practices react-native-best-practices vite-best-practices web-developer",
    "stack-scan": "audit install-guard installed-versions package-hygiene pins plugin-scout report suggest vercel-skills-scout",
    "ui-ux": "a11y-audit a11y-engineer audit build component-api design-tokens motion-best-practices preview-guard reuse shadcn-best-practices "
             "shadcn-theming tailwind-best-practices theme theming-system ui-check ui-ux-engineer ui-ux-reviewer",
    "ui-libraries": "aceternity-best-practices astryx-best-practices component-libraries mui-best-practices package-command-guard "
                    "primereact-best-practices reui-best-practices",
    "craft-layer": "asset-sourcing audit craft craft-reviewer creative-direction creative-director design-research information-design look-first motion "
                   "motion-tiers research scroll-orchestration section-decisions sections threejs-best-practices ultra-craft",
    "design-kit": "artifact auto-bundle design film in-codebase motion restore-notice slides system unread-pick version-cut",
    "secret-scanning": "commit-scan output-scan redact scan secret-scanning unicode-scan",
    "candor": "avert check gate level mode preamble straight-talk terse-output",
    "ask-ledger": "gate ledger",
    "skill-router": "compact compact-capsule route-prompt skills-used subagent-skills",
    "session-hud": "hud",
    "plugin-updater": "accept-guard session-start update-plugins",
    "all-plugins": "install uninstall",
}
NAMES = {(old, name) for old, names in OLD.items() for name in names.split()}
ALT = "|".join(sorted(OLD, key=len, reverse=True))
VAR = "$" + "{CLAUDE_PLUGIN_ROOT}"

OLD_ALLOWED = re.compile(r"(?:ARCHIVE\.md|(?:.*/)?CHANGELOG\.md|(?:.*/)?old-names\.tsv|scripts/removed-plugins\.tsv|scripts/plugin-tests\.sh|scripts/smoke/(?:ccm-install|plugin-tests)-tests\.sh|openai/test_port\.py)$|(?:rationale|templates/blocks|tests)/")
DEAD_ALLOWED = re.compile(r"(?:ARCHIVE\.md|(?:.*/)?CHANGELOG\.md|scripts/removed-plugins\.tsv|scripts/check-names\.py)$|rationale/")
NAMES_SECTION = re.compile(r"^## Old and new names$.*?(?=^## |\Z)", re.M | re.S)
OLD_COMMAND = re.compile(rf"(?:(?<![\w.@/-])([/$])|(?<![\w.@-]))({ALT}):([a-z][a-z0-9-]*)(?![\w-])")  # typed with / or $, any name counts
OLD_PATH = re.compile(rf"(?<![\w.-])(?<!old-plugins:)plugins/(?:{ALT})(?![\w-])")
POINTER = re.compile(r"rationale/\S+\s+§\s+`?$")
DEAD_FILE = re.compile(r"scripts/(?:generate\.sh|remove-plugin\.sh|build-ccm\.py|ccm-edits|lib/template-engine\.sh|taxonomy\.txt|plugin-corpus-baseline\.json"
                       r"|smoke/(?:(?:ccm-build|ccm-edits|chassis-template|preserve-block|remove-plugin|scout-names|template-engine)-tests|validate-fixtures/deference-check)\.sh)"
                       r"|templates/(?:[\w.*/-]*\.tmpl|samples)|\.chassis\.json|chassis-workflow")
CCM_NAME = re.compile(r"(?<![\w-])(\$?ccm-[a-z]+):([a-z][a-z0-9-]*)")
REPO_DOCS = re.compile(r"(?:practice|ARCHIVE|README|CLAUDE)\.md$|\.claude/|openai/[^/]+\.md$")

WHEN_INSTALLED = r"(?=\s+plugins?\b|\s+(?:is|are)(?:\s+not)?\s+(?:installed|enabled|absent)\b|(?:\s+[\w`-]+){0,3},?\s+when\s+(?:that\s+plugin\s+is\s+)?installed\b|\s+(?:not\s+)?installed\b)"
OLD_VERSION = re.compile(rf"\b({ALT}|ccm-[a-z]+)\b(?:[`*'’)(,]|\s|≥|>=?|<=?|\b(?:s|plugin|cards|is|at|least|before|since|from|older|newer|than|prior|to|version|v)\b){{1,8}}v?0\.\d+(?:\.\d+|\+)", re.I)
OWN_WORD = "|".join(old for old in OLD if "-" in old or old in ("taskmaster", "candor", "hindsight", "overseer"))  # "no testing" is English
OLD_CHECK = re.compile(rf"(?<![\w/.:@-])`?({ALT})`?(?:{WHEN_INSTALLED}|\s+(?:is|are)(?:\s+(?:not|already))?\s+(?:available|present|loaded|missing)\b|\s+if\s+installed\b)"
                       rf"|\b(?:without|if you have)\s+`?({ALT})`?(?=[\s,;:.)?])|\bno\s+`?({OWN_WORD})`?(?=[/\s,;:.)?])(?!\s+docs)", re.I)
ENABLED = re.compile(rf"\b({ALT}) (?:is )?(?:not )?(?:installed|enabled)\b", re.I)
OWNED = re.compile(rf"(?<![\w/.:@$-])({ALT})('\"'\"'|'\\''|')s ([\w./-]+)")
LABEL = re.compile(rf"([\"'`(}}]|ℹ |\\n)({ALT})(?=: \S| (?:intake:|brief check|dispatch check|scope-lock:|blocked|denied|sent the turn|let the turn|kept|redacted|left an))")
LEFT_OUT = re.compile(r"\b(system-architect|performance-engineer|observability-engineer|plugin-scout)\b")
README_POINTER = re.compile(r"""(?<!/)README(?:\.md)?`?(?:'s)?,?\s+(?:\\?"([^"\\]+)\\?"|\*([^*]+)\*|([A-Z][a-z]\w*(?:\s\w+){0,3})(?=\)))""")
PLAIN_ENGLISH = {"event-driven", "build-vs-buy", "tdd"}  # guides that count only in backticks or before "skill"
STALE_COMMENTS = {"plugins/ccm-design/parts/ui-ux/scripts/contrast.mjs"}  # its usage comment names a craft-layer path
TEXT = {".md", ".sh", ".py", ".mjs", ".js", ".ts", ".tsx", ".json", ".tsv", ".html", ".css", ".txt", ".yml", ".yaml", ".jsonl", ""}
SCRIPT = {".sh", ".py", ".ts", ".tsx", ".mjs", ".js"}

DECIDES = re.compile(r"permissionDecision\\?[\"']?\s*:\s*\\?[\"']?(?:deny|ask|\$d)|decision\\?[\"']?\s*:\s*\\?[\"']?block")
HOLDS = {  # a script in parts/ that can hold a tool call or a turn -> its row under "Hooks" in the README
    "ccm-work": {
        "testing/hooks/protect-tests.sh": "A new skip or only marker in a test file with no reason, or a write that removes every test",
        "git-workflow/hooks/no-ai-trailer.sh": "A commit, tag or PR text with a Claude trailer",
        "taskmaster/hooks/shape-guard.sh": "A project write while `/ccm-work:brainstorm` is still settling the design",
        "taskmaster/hooks/lint-on-write.sh": "A spec, card or card index that fails its lint",
        "overseer/hooks/model-gate.sh": "In an open program, a dispatch that would run on another model than its file names",
        "taskmaster/hooks/intake.sh": "On a build or redesign request, a first question batch that asks only technical picks",
        "task-runner/hooks/dispatch-check.sh": "A design, visual or copy subagent prompt with gaps",
        "ultra-deep-research/hooks/verify-return.sh": "A research agent's report that cites a page it never opened",
        "git-workflow/hooks/merge-checks.sh": "`gh pr merge` while a check is pending or failing",
        "taskmaster/hooks/preview-guard.sh": "Publishing a local mockup page as a remote artifact",
        "taskmaster/hooks/clarify-gate.sh": "A write to a project file before you have answered a question about the request, or said there is nothing to ask",
    },
    "ccm-code": {
        "code-review/hooks/scan.sh": "A comment that restates the code, commented-out code, or code replaced by a placeholder; twice a file at most",
        "code-review/hooks/density.sh": "A file with more comment than the ceiling allows; twice a file at most",
        "devops/hooks/workflow-guard.sh": "A GitHub workflow that hands secrets or a write token to untrusted code",
        "stack-scan/hooks/install-guard.sh": "Installing every skill of a third-party pack at once; a plugin install with no scope or `npm audit fix --force` asks",
        "web-dev/hooks/expo-prebuild-guard.sh": "`expo prebuild` that would wipe uncommitted native folders",
    },
    "ccm-design": {
        "ui-ux/hooks/ui-check.sh": "A turn that changed a UI file nobody looked at in a browser",
        "craft-layer/hooks/look-first.sh": "In a site build, a deploy, CI or schema write before any screenshot was viewed",
        "ui-libraries/hooks/package-command-guard.sh": "An `astryx` command that would fetch an unknown package from the registry",
        "ui-ux/hooks/preview-guard.sh": "Publishing a local mockup page as a remote artifact",
    },
    "ccm-guard": {
        "secret-scanning/hooks/scan.sh": "A write that carries a secret",
        "secret-scanning/hooks/commit-scan.sh": "A `git commit` or `git push` whose added lines hold a secret",
        "plugin-updater/hooks/accept-guard.sh": "`claude plugin install` or `update` with a flag that accepts new commands unread",
        "candor/hooks/gate.sh": "A reply that claims work is done with nothing run since the last edit, cites a line that does not exist, gives in to bare pushback, "
                                "claims a whole set was read, or leaves a run or a lockfile unfinished",
        "ask-ledger/hooks/gate.sh": "A final reply that does not say what happened to something you named, or that swaps or drops it without your yes; "
                                    "a first reply to a request that has no `Reading:` line, does not say what is open or asks you nothing",
        "candor/hooks/avert.sh": "A write, command or dispatch that does less than you asked for a reason you never gave",
    },
}


class Findings(set):
    def add_at(self, rel, text, pos, what, why):
        self.add((rel, text.count("\n", 0, pos) + 1, " ".join(what.split()), why))


def code_of(text):
    """A script without its comment lines, each kept as an empty one."""
    return "\n".join("" if re.match(r"\s*(#|//|\*|/\*)", line) else line for line in text.split("\n"))


def repo_wide(files, bad):
    for rel, text in files.items():
        if not DEAD_ALLOWED.match(rel):
            for m in DEAD_FILE.finditer(text):
                if not POINTER.search(text, max(0, m.start() - 200), m.start()):
                    bad.add_at(rel, text, m.start(), m.group(0), "dead-file: this file is gone")
        if OLD_ALLOWED.match(rel):
            continue
        if rel == "practice.md":
            text = NAMES_SECTION.sub(lambda m: "\n" * m.group(0).count("\n"), text)
        for m in OLD_COMMAND.finditer(text):
            if m.group(1) or m.group(2, 3) in NAMES:
                bad.add_at(rel, text, m.start(), m.group(0), "old-command: that plugin is gone")
        for m in OLD_PATH.finditer(text):
            if not POINTER.search(text, max(0, m.start() - 200), m.start()):
                bad.add_at(rel, text, m.start(), m.group(0), "old-path: that plugin is gone")


def unresolved(rel, text, known, also, bad):
    for m in CCM_NAME.finditer(text):
        if m.group(2) not in known.get(m.group(1), ()) and m.group(2) not in also:
            bad.add_at(rel, text, m.start(), m.group(0), "resolves to nothing")


def lost_sections(rel, text, readme, bad):
    sections = " ".join(re.findall(r"(?m)^#+ (.*)$", readme))
    for m in README_POINTER.finditer(text):
        title = " ".join(next(filter(None, m.groups())).split())
        if title not in sections:
            bad.add_at(rel, text, m.start(), m.group(0), f"the README has no section {title!r}")


def named_paths(root, plugin, rel, text, known, guides, bad):
    path, plugins, base = Path(rel), root / "plugins", root / "plugins" / plugin
    inside, md = path.relative_to(Path("plugins", plugin)).as_posix(), path.suffix == ".md"
    in_any = lambda target: any((p / target).exists() for p in plugins.glob("ccm-*"))
    unresolved(rel, text, known, guides if path.name == "kinds.tsv" else (), bad)
    for m in re.finditer(re.escape(VAR) + r"/([\w./-]+)", text):
        target = m.group(1).rstrip("/.,;:")
        if text[m.end():m.end() + 1] and text[m.end()] in "<*{":
            continue
        home = base / "/".join(inside.split("/")[:2]) if inside.startswith("parts/") and not md else base
        if not target.startswith("../..") and not (home / target).exists() and rel not in STALE_COMMENTS:
            bad.add_at(rel, text, m.start(), f"{VAR}/{target}", "is missing")
    if not md:
        return
    for m in re.finditer(rf"(?<![\w.@-])/?({ALT}):[<*]", text):
        bad.add_at(rel, text, m.start(), m.group(0), "names an old plugin")
    for m in re.finditer(r"(?<![\w/.}<>*@-])(parts/[a-z-]+/[\w./@-]*\w)|<(?:plugin|plugin root|[a-z-]+ root)>/((?:parts|skills|scripts|commands|agents|hooks|template)/[\w./-]*\w)", text):
        if not in_any(m.group(1) or m.group(2)):
            bad.add_at(rel, text, m.start(), m.group(0), "is missing")
    if "/references/" in inside and VAR in text and not re.search(r"expands\s+no\s+variables|not\s+expanded\s+here", text):
        bad.add_at(rel, text, text.index(VAR), VAR, "is opened with Read, and the page does not say that the variable stays unfilled there")
    for m in re.finditer(r"(?<![\w/.$}<>*@-])(?:template|hooks|scripts)/[\w./@-]*\.\w+", text):
        near = [(root / rel).parent / m.group(0), base / "/".join(inside.split("/")[:2]) / m.group(0)]
        if "__tests__" not in m.group(0) and not any(p.exists() for p in near) and any((part / m.group(0)).exists() for part in plugins.glob("ccm-*/parts/*")):
            bad.add_at(rel, text, m.start(), m.group(0), "sits under parts/")


def old_words(plugin, rel, text, guides, bad):
    inside, alt = rel.split("/", 2)[2], "|".join(sorted(guides, key=len, reverse=True)) or "(?!)"
    agent = inside.startswith("agents/")  # an agent looks its rubric up by name, guide included
    for m in re.finditer(rf"`({alt})`(?!\s+guide)|\b({alt})\s+skill\b|\bskills/({alt})/SKILL|\bSkill\(\W?({alt})\b", text, re.I):
        if not (agent and m.group(1)):
            bad.add_at(rel, text, m.start(), m.group(0), "is a guide now, not a skill")
    word = rf"(?<![\w/:.@,-])(?:(`)(?P<ticked>{alt})`|(?<!`)(?P<bare>{alt})(?![\w/,`-]))(\s+skill\b)?(?!\s+(?:skill|guide)\b)"
    for m in () if agent else re.finditer(word, text):
        name = m["ticked"] or m["bare"]
        if m["ticked"] or m.group(4) or not (name in PLAIN_ENGLISH or inside.startswith(f"skills/{guides[name]}/")):
            bad.add_at(rel, text, m.start(), m.group(0), "is a guide now, not a skill")
    for rx, why in ((OLD_VERSION, "compares an old plugin's version"), (OLD_CHECK, "asks for an old plugin"), (LEFT_OUT, "is not in ccm-*"),
                    (re.compile(rf"skill-path\.sh\"?\s+({ALT})\b"), "names an old plugin")):
        for m in rx.finditer(text):
            bad.add_at(rel, text, m.start(), m.group(0), why)


def messages(root, rel, text, bad):
    text = code_of(text)
    for rx, why in ((OWNED, "names an old plugin"), (LABEL, "opens with an old plugin's name"), (OLD_VERSION, "compares an old plugin's version"),
                    (ENABLED, "asks for an old plugin"), (LEFT_OUT, "is not in ccm-*")):
        for m in rx.finditer(text) if rx is not LABEL or "/hooks/" in rel else ():
            bad.add_at(rel, text, m.start(), m.group(0), why)
    for m in re.finditer(r"\b(ccm-[a-z]+)(?:'\"'\"'s|'\\''s|'s|:) ((?:parts|skills|commands|agents|scripts|hooks)/[\w./-]*\w)", text):
        if not (root / "plugins" / m.group(1) / m.group(2)).exists():
            bad.add_at(rel, text, m.start(), m.group(0), f"{m.group(1)} has no {m.group(2)}")


def whole_plugin(root, plugin, files, bad):
    base, home = root / "plugins" / plugin, f"plugins/{plugin}/"
    skills = {f.parent.name: f for f in base.glob("skills/*/SKILL.md")}
    for name, f in skills.items():
        text = f.read_text()
        body = re.sub(r"\A---\n.*?\n---\n", "", text, count=1, flags=re.S)
        size = sum(len(x) for x in re.findall(r"(?m)^(?:description|when_to_use): *(.*)$", text[:len(text) - len(body)]))
        if len(body.encode()) > 16000 or size > 500:
            bad.add_at(f"{home}skills/{name}/SKILL.md", text, 0, f"body {len(body.encode())} B, description {size} characters", "over the limits 16000 and 500")
    for f in base.glob("commands/*.md"):
        if f.stem in skills:
            bad.add_at(f"{home}commands/{f.name}", "", 0, f.stem, "is both a command and a skill")
    readme, holds = files.get(home + "README.md", ""), HOLDS.get(plugin, {})
    decide = {f.relative_to(base / "parts").as_posix() for f in base.glob("parts/*/hooks/*.sh")
              if DECIDES.search(code_of(f.read_text())) or f.name == "verify-return.sh" and "exit 2" in code_of(f.read_text())}
    for script in decide:
        if f"| {holds.get(script)} |" not in readme:
            bad.add_at(f"{home}parts/{script}", "", 0, script, "can hold a call or a turn, and the README has no row for it (rows: HOLDS in scripts/check-names.py)")
    for script in holds.keys() - decide:
        bad.add_at(home + "README.md", readme, max(0, readme.find(holds[script])), script, "cannot hold a call or a turn, and HOLDS in scripts/check-names.py says it can")
    config = files.get(home + "hooks/hooks.json", "")
    for m in re.finditer(re.escape(VAR) + r'/([^"\\]+\.sh)', config):
        if not os.access(base / m.group(1), os.X_OK):
            bad.add_at(home + "hooks/hooks.json", config, m.start(), m.group(1), "is missing or not executable")


def main():
    ap = argparse.ArgumentParser(description="Names and paths in the ccm-* plugins resolve, and no tracked file uses an old plugin or a deleted build file as live.")
    ap.add_argument("--root", type=Path, default=Path(__file__).resolve().parent.parent, help="checkout to read (default: this one)")
    root = ap.parse_args().root.resolve()
    listed = subprocess.run(["git", "-C", str(root), "ls-files", "-z"], capture_output=True, text=True)
    if listed.returncode:
        ap.error(f"{root}: {listed.stderr.strip()}")
    files = {}
    for rel in filter(None, listed.stdout.split("\0")):
        try:
            files[rel] = (root / rel).read_text(encoding="utf-8")
        except (FileNotFoundError, IsADirectoryError, UnicodeDecodeError):
            continue
    plugins = sorted({rel.split("/")[1] for rel in files if rel.startswith("plugins/ccm-")})
    if not plugins:
        ap.error(f"{root} tracks no plugins/ccm-*")

    known = {}
    for plugin in plugins:
        base = root / "plugins" / plugin
        known[plugin] = {f.parent.name for f in base.glob("skills/*/SKILL.md")} | {f.stem for kind in ("commands", "agents") for f in base.glob(kind + "/*.md")}
        rows = [line.split("\t") for lane in base.glob("parts/*/lane.tsv") for line in lane.read_text().splitlines()]
        known[plugin] |= {row[0].split(":", 1)[1] for row in rows if row[1:2] in (["hook"], ["mod"]) and row[0].startswith(plugin + ":")}
    if (root / "openai/catalog.py").is_file():
        codex = runpy.run_path(str(root / "openai/catalog.py"))
        known.update({"$" + plugin: {codex["LISTINGS"][part][0] for part in parts} for plugin, (_, _, parts) in codex["PLUGINS"].items()})
    old_names = {name for _, name in NAMES}
    guides = {f.parent.name: f.parts[-4] for f in root.glob("plugins/ccm-*/skills/*/references/*/guide.md") if f.parent.name in old_names}

    bad = Findings()
    repo_wide(files, bad)
    for rel, text in files.items():
        if REPO_DOCS.match(rel):
            unresolved(rel, text, known, (), bad)
            lost_sections(rel, text, files.get("openai/README.md" if rel.startswith("openai/") else "README.md", ""), bad)
        plugin = rel.split("/")[1] if rel.startswith("plugins/ccm-") else ""
        if not plugin or Path(rel).suffix not in TEXT or "/vendor/" in rel or Path(rel).name == "CHANGELOG.md":
            continue
        lost_sections(rel, text, files.get(f"plugins/{plugin}/README.md", ""), bad)
        if "__tests__" in rel:
            continue
        named_paths(root, plugin, rel, text, known, guides, bad)
        if rel.endswith(".md"):
            old_words(plugin, rel, text, guides, bad)
        elif Path(rel).suffix in SCRIPT and f"plugins/{plugin}/parts/" in rel:
            messages(root, rel, text, bad)
    for plugin in plugins:
        whole_plugin(root, plugin, files, bad)
    for rel, line, what, why in sorted(bad):
        print(f"{rel}:{line}: {what}: {why}")
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
