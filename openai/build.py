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

from catalog import CHECKS, GUIDES, HOST_ONLY, LISTINGS, NATIVE_FILES, RESOURCES, SCRIPTS

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
DEFAULT = ROOT / "dist/openai"
MARKETPLACE = "cc-openai"
SCHEMA = "https://agent-plugins.org/schemas/1.0.0/plugin.schema.json"
VERSION = "0.1.4"


def put(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    if isinstance(data, dict):
        data = json.dumps(data, indent=2, ensure_ascii=False) + "\n"
    path.write_text(data, encoding="utf-8")


def replace_required(text, old, new):
    if old not in text:
        raise ValueError(f"shared implementation changed, missing {old!r}")
    return text.replace(old, new)


# Keep whole, self-contained subject sections. Drop orchestration, links outside the
# selection and host-specific calls as a unit, never individual lines from an example.
HOST = re.compile(
    r"claude|AskUserQuestion|WebFetch|WebSearch|TaskCreate|ToolSearch|"
    r"\b(?:Skill|Agent|PreToolUse|PostToolUse|Opus|Sonnet|Haiku|Fable)\b|"
    r"\$ARGUMENTS|\.cc-artifacts/|(?:references|scripts|plugins|rationale)/|"
    r"skill-router|task-runner|taskmaster|subagent|worker-tier|/[\w-]+:[a-z]|"
    r"\b[\w-]+:[a-z]+-[a-z]+|\.md\b|hooks/|hook (?:fires|asks|blocks|denies)", re.I
)


def guide(path):
    body = path.read_text(encoding="utf-8")
    if path.name == "SKILL.md":
        body = body.split("\n---\n", 1)[1]
    sections = []
    for section in re.split(r"(?m)(?=^## )", body):
        if not section.startswith("## ") or HOST.search(section):
            continue
        if len(re.findall(r"(?m)^ *`{3}", section)) % 2:
            continue
        sections.append(section.strip())
    if not sections:
        raise ValueError(f"no independent reference sections: {path}")
    return "\n\n".join(sections) + "\n"


def copy_resources(name, src, skill, tracked):
    paths = [f"scripts/{f}" for f in SCRIPTS.get(name, "").split()]
    for pattern in RESOURCES.get(name, []):
        matches = [p.relative_to(src).as_posix() for p in src.glob(pattern) if p in tracked]
        if not matches:
            raise ValueError(f"missing tracked resource: {name}/{pattern}")
        paths.extend(matches)
    for path in sorted(paths):
        if src / path not in tracked or (src / path).is_symlink():
            raise ValueError(f"invalid runtime resource: {name}/{path}")
        dest = skill / path
        if name == "stack-scan" and dest.name == "ecosystems.md":
            dest = skill / "references/ecosystems.md"
        dest.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(src / path, dest)
        if path.endswith(".md") and name == "design-kit":
            put(dest, dest.read_text().replace("/design-kit:in-codebase", "dk.sh scratch"))

    if name == "design-kit":
        # The original status verb provisions a workshop and edits the project's .gitignore.
        path = skill / "scripts/dk.sh"
        text = replace_required(path.read_text(), "\nensure_ignored\n", '\nif [ "$verb" != status ]; then\nensure_ignored\n')
        text = replace_required(text, '\nmkdir -p "$DK"\n\nnow()', '\nmkdir -p "$DK"\nfi\n\nnow()')
        text = replace_required(text, 'log() { # log <outcome> [artifact]',
                                'log() {\n  [ "$verb" != status ] || return 0')
        put(path, text.replace("Every verb appends", "Every verb except status appends"))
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
    if name == "secret-scanning":
        for file in ("patterns.tsv", "patterns.sh"):
            shutil.copyfile(src / "hooks" / file, skill / "scripts" / file)
        path = skill / "scripts/scan-range.sh"
        put(path, replace_required(path.read_text(), "hooks/patterns", "scripts/patterns"))
    if name == "command-guard":
        text = (src / "hooks/destructive-guard.sh").read_text()
        # Match a path-qualified launcher in both the hook and the skill's --check mode.
        for rule in ("terraform destroy", "(terraform|tofu) apply"):
            text = replace_required(text, "\t " + rule, "\t[ /]" + rule)
        # Never import approvals from another host. Only the user's Codex home can relax a verdict.
        text = replace_required(text, 'for f in "${CLAUDE_PROJECT_DIR:-$PWD}/.claude/$ALLOW_BASENAME" '
                                '"$HOME/.claude/$ALLOW_BASENAME"; do',
                                'for f in "${CODEX_HOME:-$HOME/.codex}/$ALLOW_BASENAME"; do')
        put(skill / "scripts/destructive-guard.sh",
            text.replace(".claude/", ".codex/").replace("CLAUDE_DESTRUCTIVE_GUARD", "CC_DESTRUCTIVE_GUARD"))

    for topic in GUIDES.get(name, "").split():
        path = f"{topic}.md" if "/" in topic else f"{topic}/SKILL.md"
        put(skill / f"references/{Path(topic).name}.md", guide(src / "skills" / path))


def entrypoint(skill):
    path = skill / "SKILL.md"
    text = path.read_text()
    description = json.loads(re.search(r"(?m)^description: (.+)$", text)[1])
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
    return description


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


def add_hooks(plugin, skill, name, src):
    hooks = {}
    if name == "brain":
        hooks["SessionStart"] = [{"hooks": [command("brain.py", 5)]}]
    if name in CHECKS:
        for event, matcher, script in CHECKS[name]:
            file = skill / "scripts" / script
            if script != "destructive-guard.sh":
                body = (src / "hooks" / script).read_text()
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
                put(file, body)
            args = "bridge.py " + file.relative_to(plugin).as_posix()
            hooks.setdefault(event, []).append({"matcher": f"^({matcher})$", "hooks": [command(args, 15)]})
    if hooks:
        put(plugin / "hooks/hooks.json", {"hooks": hooks})
        script = "brain.py" if name == "brain" else "bridge.py"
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
    names = {row["name"] for row in source["plugins"]}
    if names != set(LISTINGS) | HOST_ONLY or set(LISTINGS) & HOST_ONLY:
        raise ValueError("review the marketplace inventory and update catalog.py")
    tracked = subprocess.check_output(["git", "ls-files", "-z", "plugins"], cwd=ROOT).decode()
    tracked = {ROOT / f for f in tracked.split("\0") if f}
    entries = []
    for name, (action, title, subtitle) in LISTINGS.items():
        src = ROOT / "plugins" / name
        plugin = out / "plugins" / name
        skill = plugin / "skills" / action
        # Never sweep untracked notes, local settings or caches into a shareable archive.
        for path in NATIVE_FILES.get(name, []) + ["SKILL.md"]:
            target = skill / path
            target.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(HERE / "skills" / action / path, target)
        copy_resources(name, src, skill, tracked)
        description = entrypoint(skill)
        for file in skill.rglob("*"):
            if file.is_file():
                file.chmod(0o755 if file.suffix in (".py", ".sh") else 0o644)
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
        add_hooks(plugin, skill, name, src)
        if (plugin / "hooks/hooks.json").is_file():
            # Codex CLI 0.177.4 lists portable plugin hooks only with this explicit path.
            manifest["extensions"]["com.openai"]["hooks"] = "./hooks/hooks.json"
            put(plugin / "plugin.json", manifest)
        entries.append({
            "name": name, "source": {"source": "local", "path": f"./plugins/{name}"},
            "policy": {"installation": "AVAILABLE", "authentication": "ON_INSTALL"},
            "category": "Productivity",
        })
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
        print(f"Built the Git marketplace with {len(LISTINGS)} plugins at {out}. Nothing published.")
    else:
        print(f"Built {len(LISTINGS)} plugins at {out}, {MARKETPLACE}.zip and ChatGPT ZIPs in {out / 'chatgpt'}")


if __name__ == "__main__":
    main()
