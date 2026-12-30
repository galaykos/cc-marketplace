#!/usr/bin/env python3
# Builds self-contained local plugins and upload ZIPs from tracked resources. Personal skill registration is opt-in.
"""Generate a local Codex marketplace and separate ChatGPT ZIPs from this Git checkout."""
import argparse
import json
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo

from catalog import (CHECKS, GUIDES, HOST_ONLY, LISTINGS, NATIVE_FILES, PLUGINS, RESOURCES, SCRIPTS,
                     SECTIONS, STANDS_FOR, WORDING)

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
DEFAULT = ROOT / "dist/openai"
MARKETPLACE = "cc-openai"
SCHEMA = "https://agent-plugins.org/schemas/1.0.0/plugin.schema.json"
VERSION = "1.0.0"


def put(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    if isinstance(data, dict):
        data = json.dumps(data, indent=2, ensure_ascii=False) + "\n"
    path.write_text(data, encoding="utf-8")


def replace_required(text, old, new):
    if old not in text:
        raise ValueError(f"shared implementation changed, missing {old!r}")
    return text.replace(old, new)


# localize() writes NOWHERE for a skill or agent that no Codex skill has, and its sentence goes.
NOWHERE = "\0"
# Leave out each sentence, list item, table row, code block or quotation that names the Claude host.
# guide() says when the rest of its section stays. A project's own files (README.md, AGENTS.md) are not host files.
HOST = re.compile(
    r"\0|claude|AskUserQuestion|WebFetch|WebSearch|TaskCreate|ToolSearch|"
    r"\b(?:Skill|Agent|PreToolUse|PostToolUse|Opus|Sonnet|Haiku|Fable)\b|"
    r"\$ARGUMENTS|\.cc-artifacts/|(?:references|scripts|plugins|parts|hooks|rationale)/|\bccm-|"
    r"skill-router|task-runner|taskmaster|subagent|worker-tier|"
    r"(?-i:[a-z][\w-]*\.md\b)|hook (?:fires|asks|blocks|denies)", re.I
)
# Opens by pointing at the sentence before it, so it goes with that one.
POINTS_BACK = re.compile(r"Standing:|(?:\S+\s+){0,4}?(?:it|its|them|they|both|that|this|these)\b", re.I)
ITEM = re.compile(r"\s*(?:[-*+]|\d+[.)])\s+")
ASIDE = re.compile(r"\s+\((?:[^()]|\([^()]*\))*\)")


def sentences(text):
    masked = re.sub(r"`[^`]*`", lambda code: "X" * len(code[0]), text)
    ends = [end.end() for end in re.finditer(
        r"(?<=[.!?])(?<!e\.g\.)(?<!i\.e\.)[\"'”’)*_\]]*\s+(?=[^a-z\s])", masked)]
    return [text[start:end] for start, end in zip([0, *ends], [*ends, len(text)])]


def without_asides(text, host):
    return ASIDE.sub(lambda aside: "" if host.search(aside[0]) else aside[0], text)


def portable(text, strict, host):
    text = without_asides(re.sub(r" (?:with|via) AskUserQuestion\b", "", text), host)
    kept, gone = [], False
    for sentence in sentences(text):
        gone = bool(host.search(sentence) or strict and gone and POINTS_BACK.match(sentence))
        if not gone:
            kept.append(sentence)
    return "".join(kept).rstrip()


def blocks(body):
    found, fence = [["blank", ""]], ""
    for line in body.split("\n"):
        text = line.strip()
        tick = re.match(r"`{3,}", text)
        kind = ("fence" if fence or tick else "blank" if not text else "table" if text[0] == "|"
                else "quote" if text[0] == ">" else "item" if ITEM.match(line) else "text")
        last = found[-1]
        if fence or kind == last[0] != "item" and kind != "fence" or kind == "text" and last[0] == "item":
            last[1] += "\n" + line
        else:
            found.append([kind, line])
        if tick:
            fence = "" if fence and text.startswith(fence) else fence or tick[0]
    return found[1:]


def prune(kind, text, strict, host):
    if kind == "table":
        rows, old_rows = [], text.split("\n")
        for row in old_rows:
            cells = re.split(r"(?<!\\)\|", row)
            kept = [portable(cell, strict, host) for cell in cells]
            if all(new or not old.strip() for new, old in zip(kept, cells)):
                rows.append(row if kept == [cell.rstrip() for cell in cells] else " |".join(kept).strip())
        return "\n".join(rows) if len(rows) > 2 or rows == old_rows else ""
    if kind in ("item", "text"):
        mark = ITEM.match(text)[0] if kind == "item" else ""
        rest = portable(text[len(mark):], strict, host)
        return rest and mark + rest
    return "" if host.search(text) else text


def section(text, strict=True, host=HOST):
    if not host.search(text):
        return text.strip()
    head, _, body = text.partition("\n")
    if host.search(head):
        return ""
    found = [[kind, prune(kind, old, strict, host)] for kind, old in blocks(body)]
    solid = [block for block in found if block[0] != "blank"]
    for at, block in enumerate(solid[:-1]):
        # An introduction ending in a colon goes with the block it introduced.
        after = next((kind for kind, new in solid[at + 1:] if new), "")
        if block[1].endswith(":") and not solid[at + 1][1] and (solid[at + 1][0], after) != ("item", "item"):
            block[1] = "".join(sentences(block[1])[:-1]).rstrip()
    body = re.sub(r"\n{3,}", "\n\n", "\n".join(new for kind, new in found if new or kind == "blank")).strip()
    return f"{head}\n\n{body}" if body else section(text, False, host) if strict else ""


# Claude skill, folded guide or agent. One plain word is no name to look for, except grill.
NAMES = {"grill"} | {name for name in (
    *(path.parent.name for path in ROOT.glob("plugins/ccm-*/skills/*/SKILL.md")),
    *(path.parent.name for path in ROOT.glob("plugins/ccm-*/skills/*/references/*/guide.md")),
    *(path.stem for path in ROOT.glob("plugins/ccm-*/agents/*.md"))) if "-" in name}
OWNERS = {part: plugin for plugin, (_, _, parts) in PLUGINS.items() for part in parts}


def holders():
    """Name → the part whose Codex skill has its text."""
    found = {LISTINGS[part][0]: part for part in LISTINGS}
    found.update((Path(topic).name, part) for part, topics in GUIDES.items() for topic in topics.split())
    found.update((pattern.split("/")[1], part) for part, patterns in RESOURCES.items()
                 for pattern in patterns if pattern.startswith("skills/"))
    return {**found, **{name: found[target] for name, target in STANDS_FOR.items()}}


HOLDERS = holders()


def last_sections():
    """Reference file → its headings in the last build, as ccm-* words them."""
    files = re.split(r"\n(?!#)", SECTIONS.strip())
    return {name: [line.split(" => ")[-1] for line in headings]
            for name, *headings in (file.split("\n") for file in files)}


LAST = last_sections()


def localize(text, file, part=None):
    """Put the Codex skill that has its text in the place of a Claude skill, guide or agent.

    In reading matter of `part` its own guides keep their names, as guides, and a name nobody has becomes NOWHERE.
    A script has no `part` and keeps such a name, but a ccm-x:name nobody has stops the build.
    """
    for old, new in WORDING.get(file, []):
        text = replace_required(text, old, new)
    here = {Path(topic).name for topic in GUIDES.get(part, "").split()}

    def qualified(match):
        holder = HOLDERS.get(match[1])
        if not holder and not part:
            raise ValueError(f"{file}: {match[0]} has no Codex skill, see STANDS_FOR and WORDING in catalog.py")
        return f"{OWNERS[holder]}:{LISTINGS[holder][0]}" if holder else NOWHERE

    def bare(match):
        name, noun = STANDS_FOR.get(match[1], match[1]), match[2]
        if name == "event-driven" and not noun and match.string[match.start() - 1] != "`":
            return name  # plain English
        if name not in HOLDERS:
            return NOWHERE if part else name
        if noun == "guide" or name in here:
            return name
        return LISTINGS[HOLDERS[name]][0]

    if here:
        own = "|".join(sorted(here, key=len, reverse=True))
        text = re.sub(rf"(?<![\w/.:-])({own})(`?\s+)skill\b(?:\s+\(({own}) guide\))?",
                      lambda match: f"{match[3] or match[1]}{match[2]}guide", text)
    text = re.sub(r"/?\bccm-[a-z]+:([a-z][\w-]*)", qualified, text)
    known = "|".join(sorted(NAMES, key=len, reverse=True))
    return re.sub(rf"(?<![\w/.:-])({known})(?![\w/-]|\.\w)(?=(?:`?\s+(skill|guide)\b)?)", bare, text)


def reading(text, file, part):
    """A Markdown resource keeps its host details. It loses each sentence that names what nobody has here."""
    pieces = re.split(r"(?m)(?=^## )", localize(text, file, part))
    kept = [section(piece, host=re.compile(NOWHERE)) + "\n\n" if NOWHERE in piece else piece for piece in pieces]
    return "".join(kept).rstrip("\n") + "\n"


def guide(path, topic, part):
    """A section of the last build ships without what names the host. A newer one ships only whole, asides apart."""
    body = localize(path.read_text(encoding="utf-8"), f"{topic}.md", part)
    if path.name == "SKILL.md":
        body = body.split("\n---\n", 1)[1]
    last = LAST.get(f"{LISTINGS[part][0]}/references/{topic}.md", [])
    parts = []
    for text in re.split(r"(?m)(?=^## )", body):
        kept = section(text) if text.startswith("## ") else ""
        if kept and (kept.split("\n")[0] in last or kept.split() == without_asides(text, HOST).split()):
            parts.append(kept)
    if not parts:
        raise ValueError(f"no independent reference sections: {path}")
    return "\n\n".join(parts) + "\n"


def skill_dir(src, name):
    """A skill folded into another one sits in that skill's references/, with guide.md for SKILL.md."""
    found = [d for d in (src / "skills" / name, *src.glob(f"skills/*/references/{name}")) if d.is_dir()]
    if len(found) != 1:
        raise ValueError(f"expected one skill {name} in {src.name}")
    return found[0]


def relocate(data):
    """Paths a script names or prints. A part's files sit in its skill here, hook scripts in scripts/."""
    def path(match):
        part = match[1].decode()
        return f"skills/{LISTINGS[part][0]}/{'scripts/' if match[2] else ''}".encode() if part in LISTINGS else match[0]
    return re.sub(rb"\bparts/([\w-]+)/(hooks/)?", path, data)


def copy_resources(name, src, skill, tracked):
    files = {f"scripts/{f}": src / "parts" / name / "scripts" / f for f in SCRIPTS.get(name, "").split()}
    for pattern in RESOURCES.get(name, []):
        base, prefix, inner = src / "parts" / name, "", pattern
        if pattern.startswith("skills/"):
            _, owner, inner = pattern.split("/", 2)
            base, prefix = skill_dir(src, owner), f"skills/{owner}/"
        matches = {prefix + p.relative_to(base).as_posix(): p for p in base.glob(inner) if p in tracked}
        if not matches:
            raise ValueError(f"missing tracked resource: {name}/{pattern}")
        files.update(matches)
    for path, origin in files.items():
        if origin not in tracked or origin.is_symlink():
            raise ValueError(f"invalid runtime resource: {name}/{path}")
        dest = skill / path
        if name == "stack-scan" and dest.name == "ecosystems.md":
            dest = skill / "references/ecosystems.md"
        dest.parent.mkdir(parents=True, exist_ok=True)
        dest.write_bytes(relocate(origin.read_bytes()))
        if path.startswith("vendor/"):
            continue
        text = dest.read_text(encoding="utf-8")
        if name == "design-kit":
            text = text.replace("/ccm-design:in-codebase", "dk.sh scratch").replace("/ccm-design:system", "dk.sh system")
        put(dest, reading(text, dest.name, name) if dest.suffix == ".md" else localize(text, dest.name))

    if name == "design-kit":
        # The original status verb provisions a workshop and edits the clone's ignore list.
        path = skill / "scripts/dk.sh"
        text = replace_required(path.read_text(), "\nensure_ignored\n", '\nif [ "$verb" != status ]; then\nensure_ignored\n')
        text = replace_required(text, '\nmkdir -p "$DK"\n\nnow()', '\nmkdir -p "$DK"\nfi\n\nnow()')
        text = replace_required(text, 'log() { # log <outcome> [artifact]',
                                'log() {\n  [ "$verb" != status ] || return 0')
        put(path, text.replace("Every verb appends", "Every verb except status appends"))
        for file in ("artifact-bundle.py", "board-build.py", "deck-build.py", "system-extract.py"):
            path = skill / "scripts" / file
            put(path, replace_required(path.read_text(), '"..", "..", "..", "skills"', '"..", "skills"'))
    if name == "stack-scan":
        # A version probe can start a container or fetch an image through a runtime shim.
        path = skill / "scripts/scan.sh"
        text = replace_required(path.read_text(), "| Installed |", "| Resolution or runtime |")
        text = replace_required(text, 'inst=$(have ', 'inst="not probed"\n  [[ ${CC_SCAN_RUNTIMES:-0} == 1 ]] && inst=$(have ')
        put(path, replace_required(text, 'echo "not installed"', 'echo "unavailable"'))
    if name == "ultra-deep-research":
        path = skill / "scripts/verdict-lint.sh"
        check_sources = ('[ "$fail" -eq 0 ] || exit "$fail"\n'
                         'python3 "$(dirname "$0")/distinct_sources.py" <<< "$input"')
        put(path, replace_required(path.read_text(), "exit $fail", check_sources))
    if name in ("taskmaster", "task-runner"):
        shutil.copyfile(HERE / "runtime/coverage_ids.py", skill / "scripts/coverage_ids.py")
    if name == "taskmaster":
        path = skill / "skills/task-cards/references/agent-tags.md"
        vocab = path.read_text().split("## Closed vocabulary", 1)[1].split("- Always emit the field", 1)[0]
        put(path, "# Card roles\n\n## Closed vocabulary" + vocab.rstrip() + "\n")
        path = skill / "scripts/card-shape-lint.sh"
        put(path, replace_required(path.read_text(), "/../../../skills/", "/../skills/"))
    if name == "secret-scanning":
        for file in ("patterns.tsv", "patterns.sh"):
            shutil.copyfile(src / "parts" / name / "hooks" / file, skill / "scripts" / file)
        path = skill / "scripts/scan-range.sh"
        put(path, replace_required(path.read_text(), "hooks/patterns", "scripts/patterns"))

    for topic in GUIDES.get(name, "").split():
        owner, _, inner = topic.partition("/")
        folder = skill_dir(src, owner)
        path = folder / f"{inner}.md" if inner else folder / "SKILL.md"
        title = Path(topic).name
        put(skill / f"references/{title}.md",
            guide(path if inner or path.is_file() else folder / "guide.md", title, name))


def entrypoint(skill):
    path = skill / "SKILL.md"
    text = path.read_text()
    if (skill / "scripts").exists():
        head, body = text.split("\n---\n", 1)
        text = head + "\n---\n\n" + (
            "For local commands, set `S` to the absolute directory containing this SKILL.md and run\n"
            "from the project root. Follow the project’s runtime and permissions. If tools or files\n"
            "are unavailable, work from supplied evidence and say which checks remain unrun.\n"
        ) + body
    docs = sorted(p.relative_to(skill) for p in skill.rglob("*.md") if p != path)
    if docs:
        text += "\n## Optional references\n\nRead only the relevant topic. Verify version-sensitive guidance against the installed release.\n\n"
        for doc in docs:
            text += f"- [{doc.stem.replace('-', ' ')}]({doc.as_posix()})\n"
    put(path, text)


def with_write_baseline(body, name):
    # Both shared scripts normally timestamp the *previous* tool's completion. There is no
    # previous event on a new thread. Start the window before Bash, using the same state path.
    security = name == "security"
    marker = "bash-effects.mark" if security else "bash-effects-scan.mark"
    anchor = "  command -v jq >/dev/null 2>&1 || exit 0\n"
    # Security only records the baseline here. Secret scanning still checks the command itself.
    finish = "exit 0" if security else ":"
    added = f"""  if printf '%s' "$input" | jq -e '.hook_event_name == "PreToolUse" and .tool_name == "Bash"' >/dev/null; then
    {{ IFS= read -r cwd; IFS= read -r sess; }} < <(printf '%s' "$input" | jq -r '.cwd // "", .session_id // ""')
    if root=$(cc_state_root "$cwd"); then
      cc_bash_effects_mark "$root" "$(cc_plugin_state "$root" {name})/{marker}" "$sess"
    fi
    {finish}
  fi
"""
    return replace_required(body, anchor, anchor + added)


def add_hooks(plugin, skill, name, src, hooks):
    if name == "brain":
        hooks.setdefault("SessionStart", []).append({"hooks": [command("brain.py", 5)]})
    if name in CHECKS:
        for event, matcher, script in CHECKS[name]:
            file = skill / "scripts" / script
            body = (src / "parts" / name / "hooks" / script).read_text()
            if script in ("write-scan.sh", "scan.sh"):
                body = with_write_baseline(body, name)
            if script == "package-command-guard.sh":
                body = replace_required(body, 'tool="${w[$i]}"', 'tool="${w[$i]##*/}"')
            if script == "expo-prebuild-guard.sh":
                body = replace_required(body, 'case "${w[$i]}" in npx', 'case "${w[$i]##*/}" in npx')
            if script == "workflow-guard.sh":
                # Use contextual edits only for reconstruction. Inspect just additions for new findings.
                body = replace_required(body, ".edits // [{old_string", ".patch_hunks // .edits // [{old_string")
            if script == "no-ai-trailer.sh":
                body = replace_required(body, "(claude|anthropic)", "(claude|anthropic|codex|openai|chatgpt)")
                body = replace_required(body, "claude code|🤖", "(claude code|codex|chatgpt)|🤖")
                body = body.replace("CLAUDE_AI_TRAILER", "CC_AI_TRAILER")
                body = body.replace('remove the "Co-Authored-By: Claude …" trailer and any "Generated with Claude Code" line',
                                    "remove generated attribution lines")
            put(file, localize(body, script))
            args = "bridge.py " + file.relative_to(plugin).as_posix()
            hooks.setdefault(event, []).append({"matcher": f"^({matcher})$", "hooks": [command(args, 15)]})
    if name == "brain" or name in CHECKS:
        script = "brain.py" if name == "brain" else "bridge.py"
        (plugin / "hooks").mkdir(exist_ok=True)
        shutil.copyfile(HERE / "runtime" / script, plugin / "hooks" / script)


def command(args, timeout):
    script, _, params = args.partition(" ")
    cmd = 'python3 "${PLUGIN_ROOT}/hooks/' + script + '" ' + params
    return {"type": "command", "command": cmd.rstrip(), "timeout": timeout}


def archive(root, path, *, prefix="", include=None):
    # Stable order, modes and dates. Only package the requested build products.
    files = sorted(f for f in root.rglob("*") if f.is_file()
                   and "__pycache__" not in f.relative_to(root).parts
                   and (include is None or f.relative_to(root).parts[0] in include))
    path.parent.mkdir(parents=True, exist_ok=True)
    with ZipFile(path, "w") as output:
        for file in files:
            entry = ZipInfo(prefix + file.relative_to(root).as_posix())
            entry.create_system = 3
            entry.external_attr = (0o100755 if file.suffix in (".py", ".sh") else 0o100644) << 16
            output.writestr(entry, file.read_bytes(), compress_type=ZIP_DEFLATED)


def build(out, *, archives=True):
    source = json.loads((ROOT / ".claude-plugin/marketplace.json").read_text())
    listing = subprocess.check_output(["git", "ls-files", "-z", "plugins"], cwd=ROOT).decode()
    tracked = {ROOT / f for f in listing.split("\0") if f}
    found = {row["name"]: set() for row in source["plugins"]}
    for name, part in re.findall(r"(?:^|\0)plugins/([^/]+)/parts/([^/]+)/", listing):
        found.setdefault(name, set()).add(part)
    shipped = {name: set(parts) for name, (_, _, parts) in PLUGINS.items()}
    if ({name: parts - HOST_ONLY for name, parts in found.items() if name not in HOST_ONLY} != shipped
            or HOST_ONLY - set(found).union(*found.values())
            or sorted(LISTINGS) != sorted(part for parts in shipped.values() for part in parts)):
        raise ValueError("review the marketplace inventory and update catalog.py")
    entries = []
    for name, (title, subtitle, parts) in PLUGINS.items():
        src = ROOT / "plugins" / name
        plugin = out / "plugins" / name
        skills = {part: plugin / "skills" / LISTINGS[part][0] for part in parts}
        for part, skill in skills.items():
            # Never sweep untracked notes, local settings or caches into a shareable archive.
            for path in NATIVE_FILES.get(part, []) + ["SKILL.md"]:
                target = skill / path
                target.parent.mkdir(parents=True, exist_ok=True)
                shutil.copyfile(HERE / "skills" / skill.name / path, target)
            copy_resources(part, src, skill, tracked)
            entrypoint(skill)
            for file in skill.rglob("*"):
                if file.is_file():
                    file.chmod(0o755 if file.suffix in (".py", ".sh") else 0o644)
        description = " ".join([subtitle + ".", *(f"{LISTINGS[part][1]}: {LISTINGS[part][2]}." for part in parts)])
        manifest = {
            "$schema": SCHEMA, "name": name, "version": VERSION,
            "author": source["owner"], "description": description,
            "license": "MIT", "repository": "https://github.com/galaykos/cc-marketplace",
            "extensions": {"com.openai": {"interface": {
                "displayName": title, "shortDescription": subtitle,
                "longDescription": description, "developerName": source["owner"]["name"],
                "category": "Productivity",
            }}},
        }
        put(plugin / "plugin.json", manifest)
        shutil.copyfile(ROOT / "LICENSE", plugin / "LICENSE")
        # ChatGPT packages exclude local hooks.
        if archives:
            archive(plugin, out / f"chatgpt/{name}.zip")
        hooks = {}
        for part, skill in skills.items():
            add_hooks(plugin, skill, part, src, hooks)
        if hooks:
            put(plugin / "hooks/hooks.json", {"hooks": hooks})
            # Codex CLI 0.177.4 lists portable plugin hooks only with this explicit path.
            manifest["extensions"]["com.openai"]["hooks"] = "./hooks/hooks.json"
            put(plugin / "plugin.json", manifest)
        entries.append({
            "name": name, "source": {"source": "local", "path": f"./plugins/{name}"},
            "policy": {"installation": "AVAILABLE", "authentication": "ON_INSTALL"},
            "category": "Productivity",
        })
    for name, headings in LAST.items():
        text = "".join(path.read_text(encoding="utf-8") for path in out.glob(f"plugins/*/skills/{name}"))
        gone = [heading for heading in headings if heading not in text.split("\n")]
        if gone:
            raise ValueError(f"{name} lost {', '.join(gone)}, see SECTIONS in catalog.py")
    put(out / ".agents/plugins/marketplace.json", {
        "name": MARKETPLACE, "interface": {"displayName": "CC Marketplace for OpenAI"}, "plugins": entries,
    })

    if not archives:
        build_skill(out / "skills/all-plugins")
        shutil.copyfile(ROOT / "LICENSE", out / "LICENSE")
        shutil.copyfile(HERE / "MARKETPLACE.md", out / "README.md")
        return
    shutil.copyfile(HERE / "install.py", out / "install.py")
    shutil.copyfile(HERE / "INSTALL.md", out / "README.md")
    archive(out, out / f"{MARKETPLACE}.zip", prefix=f"{MARKETPLACE}/",
            include={".agents", "plugins", "install.py", "README.md"})


def build_skill(target):
    source = HERE / "skills/all-plugins"
    for relative in ("SKILL.md", "agents/openai.yaml"):
        path = target / relative
        path.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(source / relative, path)
    (target / "scripts").mkdir()
    shutil.copyfile(HERE / "install.py", target / "scripts/install.py")


def register_skill(target):
    # Only the launcher is personal. Each checkout opts into the Git marketplace.
    target.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=target.parent) as work:
        stage = Path(work) / "all-plugins"
        build_skill(stage)
        put(stage / ".cc-openai-skill", "all-plugins\n")
        replace_managed(stage, target, ".cc-openai-skill")


def check_target(target, marker):
    if target.is_symlink() or (target.exists() and not (target / marker).is_file()):
        raise ValueError(f"refusing to replace an unmanaged directory: {target}")


def replace_managed(stage, target, marker):
    check_target(target, marker)
    previous = stage.parent / "previous"
    if target.exists():
        target.rename(previous)
    try:
        stage.rename(target)
    except OSError:
        if previous.exists():
            previous.rename(target)
        raise


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--output", type=Path, default=DEFAULT)
    mode.add_argument("--github-marketplace", action="store_true",
                      help="build the Git distribution in dist/cc-openai without publishing")
    mode.add_argument("--register-skill", action="store_true",
                      help="register just the personal GitHub-backed all-plugins skill")
    args = parser.parse_args()
    if args.register_skill and (sys.version_info < (3, 11) or not shutil.which("codex")):
        parser.error("all-plugins needs Python 3.11+ and the Codex CLI")
    try:
        if args.register_skill:
            skill = Path.home() / ".agents/skills/all-plugins"
            register_skill(skill)
            print(f"Registered {skill}. No plugins enabled by setup.")
            print("In a fresh local Codex project chat, select $all-plugins and add --scope local.")
            return
        out = (DEFAULT.parent / MARKETPLACE if args.github_marketplace else args.output.absolute())
        check_target(out, ".cc-openai-build")
        out.parent.mkdir(parents=True, exist_ok=True)
        with tempfile.TemporaryDirectory(dir=out.parent) as work:
            stage = Path(work) / "build"
            build(stage, archives=not args.github_marketplace)
            put(stage / ".cc-openai-build", VERSION + "\n")
            replace_managed(stage, out, ".cc-openai-build")
    except (ValueError, OSError) as error:
        parser.error(str(error))
    if args.github_marketplace:
        print(f"Built the Git marketplace with {len(PLUGINS)} plugins at {out}. Nothing published.")
    else:
        print(f"Built {len(PLUGINS)} plugins at {out}, {MARKETPLACE}.zip and ChatGPT ZIPs in {out / 'chatgpt'}")


if __name__ == "__main__":
    main()
