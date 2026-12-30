#!/usr/bin/env python3
# Exercises the built packages and hook protocol using local fixtures. Does not trust hooks, call a model or upload ZIPs.
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
import unittest
from zipfile import ZipFile

from build import build, HOST, localize, MARKETPLACE, reading, SCHEMA, section
from catalog import CHECKS, GUIDES, HOST_ONLY, LISTINGS, PLUGINS

OWNER = {part: name for name, (_, _, parts) in PLUGINS.items() for part in parts}


def run(*args, cwd, env=None, data=None, expected=0):
    result = subprocess.run(args, cwd=cwd, env=env, input=data, text=True,
                            capture_output=True, timeout=30)
    if result.returncode != expected:
        raise AssertionError(f"{args} returned {result.returncode}, expected {expected}\n"
                             f"{result.stdout[:600]}\n{result.stderr[:600]}")
    return result.stdout


def table(name, on):
    return f'[plugins."{name}@{MARKETPLACE}"]\nenabled = {json.dumps(on)}\n'


class PortTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        tmp = tempfile.TemporaryDirectory(prefix="OpenAI plugin test ")
        cls.addClassCleanup(tmp.cleanup)
        cls.market = Path(tmp.name) / "built marketplace"
        build(cls.market)

    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.project = Path(tmp.name)
        self.env = dict(PATH=os.environ["PATH"], HOME=tmp.name, TMPDIR=tmp.name,
                        CODEX_HOME=str(self.project / "profile"), PYTHONDONTWRITEBYTECODE="1")
        (self.project / "profile").mkdir()

    def skill(self, part):
        return self.market / "plugins" / OWNER[part] / "skills" / LISTINGS[part][0]

    def script(self, name, script, *args, **kwargs):
        test = self.skill(name) / "scripts" / script
        return run({".py": "python3", ".mjs": "node"}.get(test.suffix, "bash"), test, *args,
                   cwd=self.project, env=self.env, **kwargs)

    def test_review_covers_catalog(self):
        readme = Path(__file__).with_name("README.md").read_text()
        linked = set(re.findall(r"\[([\w-]+)\]\(\.\./plugins/", readme))
        self.assertLessEqual(set(LISTINGS), linked)
        # The review predates ccm-*. Once it links one of them, it must name every plugin and part.
        if "](../plugins/ccm-" in readme:
            self.assertEqual(linked, {*PLUGINS, *LISTINGS, *HOST_ONLY})
        for name, (action, _, _) in LISTINGS.items():
            self.assertIn(f"(skills/{action}/SKILL.md)", readme, name)
            self.assertTrue(Path(__file__).with_name("skills").joinpath(action, "SKILL.md").is_file())

    def test_standalone_bundle(self):
        with ZipFile(self.market / f"{MARKETPLACE}.zip") as archive:
            self.assertIsNone(archive.testzip())
            expected = {f"{MARKETPLACE}/" + file.relative_to(self.market).as_posix()
                        for file in self.market.rglob("*") if file.is_file() and "__pycache__" not in file.parts
                        and file.relative_to(self.market).parts[0] in {"plugins", ".agents", "install.py", "README.md"}}
            self.assertEqual(set(archive.namelist()), expected)
            archive.extractall(self.project)
        bundle = self.project / MARKETPLACE
        self.assertEqual((bundle / "README.md").read_bytes(), Path(__file__).with_name("INSTALL.md").read_bytes())
        preview = run(sys.executable, "-I", bundle / "install.py", "--all", "--dry-run",
                      cwd=self.project, env=self.env)
        self.assertEqual(preview.strip(), "User selection: " + ", ".join(PLUGINS))

    def test_packages(self):
        index = json.loads((self.market / ".agents/plugins/marketplace.json").read_text())
        self.assertEqual(index["name"], MARKETPLACE)
        self.assertEqual([row["name"] for row in index["plugins"]], list(PLUGINS))
        self.assertEqual({name: len(parts) for name, (_, _, parts) in PLUGINS.items()},
                         {"ccm-work": 11, "ccm-code": 9, "ccm-design": 4, "ccm-guard": 3})
        hooks = 0
        for row in index["plugins"]:
            name = row["name"]
            parts = PLUGINS[name][2]
            plugin = self.market / row["source"]["path"]
            docs = {LISTINGS[part][0]: self.skill(part) / "SKILL.md" for part in parts}
            with self.subTest(name=name):
                self.assertEqual(plugin, self.market / "plugins" / name)
                manifest = json.loads((plugin / "plugin.json").read_text())
                self.assertEqual(manifest["name"], name)
                self.assertEqual(manifest["$schema"], SCHEMA)
                ui = manifest["extensions"]["com.openai"]["interface"]
                for key in ["shortDescription", "displayName"]:
                    self.assertTrue(0 < len(ui[key]) <= 30)
                for action, doc in docs.items():
                    self.assertTrue(doc.read_text().startswith(f"---\nname: {action}\ndescription: "))
                self.assertCountEqual(plugin.rglob("SKILL.md"), docs.values())
                if (plugin / "hooks/hooks.json").is_file():
                    events = json.loads((plugin / "hooks/hooks.json").read_text())["hooks"]
                    hooks += sum(len(group["hooks"]) for groups in events.values() for group in groups)
                with ZipFile(self.market / f"chatgpt/{name}.zip") as archive:
                    self.assertIsNone(archive.testzip())
                    local = manifest["extensions"]["com.openai"]
                    if {"brain", *CHECKS} & set(parts):
                        self.assertEqual(local.pop("hooks"), "./hooks/hooks.json")
                    self.assertEqual(json.loads(archive.read("plugin.json")), manifest)
                    self.assertNotIn("hooks", manifest["extensions"]["com.openai"])
                    for entry in archive.namelist():
                        self.assertFalse(entry.startswith("/") or ".." in Path(entry).parts)
                        self.assertNotRegex(entry, r"(^|/)(hooks|tests|__tests__|\.claude|__pycache__|evals)/")
                        if entry != "plugin.json":
                            self.assertEqual(archive.read(entry), (plugin / entry).read_bytes())
                        if entry.endswith(".md"):
                            text = archive.read(entry).decode()
                            self.assertNotRegex(text, r"CLAUDE_PLUGIN|AskUserQuestion|WebFetch|"
                                                r"\$ARGUMENTS|/[\w-]+:[a-z][\w-]*`")
                    for action, doc in docs.items():
                        for ref in re.findall(r"\]\(([^)]+\.md)\)|\$S/(scripts/[\w.-]+\.\w+)", doc.read_text()):
                            self.assertIn(f"skills/{action}/" + (ref[0] or ref[1]), archive.namelist())
                for script in plugin.rglob("*.sh"):
                    run("bash", "-n", script, cwd=self.project)
                for script in plugin.rglob("*.py"):
                    compile(script.read_bytes(), str(script), "exec")
        self.assertEqual(hooks, 14)

    def test_reference_sections(self):
        found = []
        for line in SECTIONS.strip().split("\n"):
            if not line.startswith("#"):
                file, = self.market.glob(f"plugins/*/skills/{line}")
                found = re.findall(r"(?m)^#{1,6} .+$", re.sub(r"(?ms)^ *```.*?^ *```", "", file.read_text()))
                continue
            with self.subTest(file=file.name, heading=line):
                self.assertIn(line.split(" => ")[-1], found)
        for part, topics in GUIDES.items():
            for topic in topics.split():
                text = (self.skill(part) / f"references/{Path(topic).name}.md").read_text()
                self.assertIsNone(HOST.search(text), topic)

    def test_host_sentences(self):
        text = """## Pick a store

Measure first (see `references/store.md`). The ccm-code plugin owns the rest. It asks before it edits. Keep one writer.

- Ask with AskUserQuestion: Redis or a table.
- Load the agent.
- Cap the size. Read `limits.md` for numbers.

Then run:

```sh
bash "${CLAUDE_PLUGIN_ROOT}/check.sh"
```

| Engine | Note |
|---|---|
| Redis | in memory |
| Claude | none |
"""
        self.assertEqual(section(text), """## Pick a store

Measure first. Keep one writer.

- Ask: Redis or a table.
- Cap the size.

| Engine | Note |
|---|---|
| Redis | in memory |""")
        self.assertEqual(section("## Routing\n\nLoad the ccm-code skill.\n"), "")

    def test_names_move_to_codex(self):
        text = """# Limits

Rates sit in `threat-modeling`. Schema rules are `sql-best-practices`. Ask the code-reviewer. It reads the diff.
See the build-vs-buy guide of `approach-deliberation` (or plan-before-code).

## Next

The `api-auth` skill and `ccm-design:motion-tiers` stay. An event-driven design needs `.cc-artifacts/`.

## Agents

- Load spec-adversary.
"""
        self.assertEqual(reading(text, "x.md", "security"), """# Limits

Rates sit in `threat-modeling`. Schema rules are `review-sql`. See the build-vs-buy guide of `compare-options`.

## Next

The `review-boundaries` skill and `ccm-design:direct-interface` stay. An event-driven design needs `.cc-artifacts/`.
""")
        self.assertEqual(localize("/ccm-code:security-audit, the threat-modeling skill, code-reviewer", "x.sh"),
                         "ccm-code:review-boundaries, the review-boundaries skill, code-reviewer")
        with self.assertRaisesRegex(ValueError, "x.sh: ccm-work:verify-teeth has no Codex skill"):
            localize("run ccm-work:verify-teeth", "x.sh")

    def test_built_text_names_only_what_codex_has(self):
        # Misses a name of one plain word (film, verifier) unless it is written ccm-x:name, and the vendor files.
        source = Path(__file__).resolve().parents[1] / "plugins"
        names = {path.parent.name for pattern in ("SKILL.md", "references/*/guide.md")
                 for path in source.glob(f"ccm-*/skills/*/{pattern}")}
        names |= {path.stem for path in source.glob("ccm-*/agents/*.md")}
        self.assertLessEqual({"sql-best-practices", "mariadb-best-practices", "code-reviewer"}, names)
        known = "|".join(sorted({"grill", *(name for name in names if "-" in name)}, key=len, reverse=True))
        mention = re.compile(rf"[\w./-]*(?<![\w-])({known})(?![\w-])[\w./-]*(?=(`?\s+skill\b)?)")
        # A script's own name, a state key or a plain English word, not a skill to open.
        other_use = {("dk.sh", "in-codebase"), ("dk-usage.sh", "in-codebase"), ("scan.sh", "secret-scanning"),
                     ("where-we-stand.sh", "where-we-stand"), ("verify-teeth-lint.sh", "verify-teeth"),
                     ("card-lint-record.sh", "verify-teeth"), ("system-design.md", "event-driven")}
        guides = {path.stem: path.parts[-3] for path in self.market.glob("plugins/*/skills/*/references/*.md")}
        for file in (self.market / "plugins").rglob("*"):
            if not file.is_file() or "vendor" in file.parts:
                continue
            text = file.read_text()
            plugin, *inner = file.relative_to(self.market / "plugins").parts
            skill = self.market / "plugins" / plugin / Path(*inner[:2])
            # Pointers into this repository, and lookups that run only inside Claude Code.
            text = re.sub(r"rationale/derivations/.*|join\(root, '[^']*'\)", "", text)
            with self.subTest(file=file.relative_to(self.market).as_posix()):
                self.assertNotIn("\0", text)
                self.assertLessEqual(set(re.findall(r"/?\bccm-[a-z]+:[a-z][\w-]*", text)),
                                     {f"{OWNER[part]}:{action}" for part, (action, _, _) in LISTINGS.items()})
                lost = []
                for found in mention.finditer(text):
                    said, name = found[0].rstrip(".").removeprefix("S/").lstrip("/"), found[1]
                    near = text[max(0, found.start() - 80):found.end() + 80]
                    own = file.suffix == ".md" and said == name and not found[2] and guides.get(name) == skill.name
                    guide = f"{name} guide" in near and guides.get(name, "?") in near
                    path = "." in said and ((skill / said).exists() or (file.parent / said).exists())
                    if not (own or guide or path or (file.name, name) in other_use):
                        lost.append(near)
                self.assertFalse(lost)

    @unittest.skipUnless(shutil.which("codex"), "optional local Codex CLI")
    def test_isolated_install(self):
        def codex(*args):
            return json.loads(run("codex", "plugin", *args, "--json", cwd=self.project, env=self.env))
        codex("marketplace", "add", self.market)
        for name, (_, _, parts) in PLUGINS.items():
            result = codex("add", f"{name}@{MARKETPLACE}")
            installed = Path(result["installedPath"])
            for part in parts:
                self.assertTrue((installed / f"skills/{LISTINGS[part][0]}/SKILL.md").is_file())
            self.assertEqual((installed / "hooks/hooks.json").is_file(), bool({"brain", *CHECKS} & set(parts)))
        state = codex("list", "--marketplace", MARKETPLACE)
        self.assertEqual({p["name"] for p in state["installed"] if p["enabled"]}, set(PLUGINS))
        self.check_discovery()

    def check_discovery(self, cwd=None, empty=False, personal=False):
        cwd = cwd or self.project
        # Plugin installation alone does not confirm that Codex discovered its skills and hooks.
        server = subprocess.Popen(["codex", "app-server"], text=True, stdin=subprocess.PIPE,
                                  stdout=subprocess.PIPE, stderr=subprocess.DEVNULL,
                                  env=self.env, cwd=cwd)

        def request(identifier, method, params):
            payload = {"jsonrpc": "2.0", "id": identifier, "method": method, "params": params}
            server.stdin.write(json.dumps(payload) + "\n")
            server.stdin.flush()
            for line in server.stdout:
                reply = json.loads(line)
                if reply.get("id") == identifier:
                    self.assertNotIn("error", reply)
                    return reply["result"]
            self.fail(f"app-server closed during {method}")

        try:
            request(1, "initialize", {"clientInfo": {"name": "port-test", "version": "1.0"},
                                      "capabilities": {"experimentalApi": True}})
            server.stdin.write('{"jsonrpc":"2.0","method":"initialized","params":{}}\n')
            for idx, key in enumerate(("skills", "hooks"), 2):
                data = request(idx, key + "/list", {"cwds": [str(cwd)]})["data"][0]
                self.assertFalse(data["errors"])
                if personal and key == "skills":
                    direct = [s["name"] for s in data[key]
                              if s["scope"] == "user" and s["enabled"] and not s.get("pluginId")]
                    self.assertEqual(direct, ["all-plugins"])
                found = [item for item in data[key] if (item.get("pluginId") or "").endswith("@" + MARKETPLACE)]
                if empty:
                    self.assertFalse(found)
                elif key == "skills":
                    self.assertEqual({s["name"] for s in found}, {f"{OWNER[n]}:{v[0]}" for n, v in LISTINGS.items()})
                else:
                    self.assertEqual(len(found), 1 + sum(map(len, CHECKS.values())))
                    self.assertTrue(all(h["trustStatus"] == "untrusted" for h in found))
        finally:
            server.terminate()
            server.stdin.close()
            server.stdout.close()
            server.wait(timeout=10)

    def hook(self, part, command="", tool="Bash", event="PreToolUse"):
        plugin = self.market / "plugins" / OWNER[part]
        groups = json.loads((plugin / "hooks/hooks.json").read_text())["hooks"][event]
        payload = json.dumps(dict(cwd=str(self.project), session_id="fixture", hook_event_name=event,
                                  tool_name=tool, tool_input={"command": command}))
        answers = []
        for group in groups:
            if not re.search(group.get("matcher", ""), tool):
                continue
            for hook in group["hooks"]:
                out = run("sh", "-c", hook["command"], cwd=self.project,
                          env=dict(self.env, PLUGIN_ROOT=str(plugin)), data=payload)
                if out:
                    answer = json.loads(out)["hookSpecificOutput"]
                    self.assertEqual(answer["hookEventName"], event)
                    self.assertIn(answer.get("permissionDecision"), (None, "deny"))
                    answers.append(answer)
        return answers

    def installer(self, market, *args):
        import install
        from unittest.mock import patch
        with (patch.object(install, "DEFAULT", market), patch.dict(os.environ, self.env, clear=True),
              patch("sys.argv", ["install.py", *map(str, args)])):
            install.main()

    @unittest.skipUnless(shutil.which("codex"), "optional local Codex CLI")
    def test_cli_installer(self):
        self.installer(self.market, "ccm-code", "ccm-work")
        self.installer(self.market, "ccm-code")
        self.installer(self.market, "--scope", "user", "--update")
        report = run("codex", "plugin", "list", "--json", "--marketplace", MARKETPLACE,
                     cwd=self.project, env=self.env)
        self.assertEqual({p["name"] for p in json.loads(report)["installed"]}, {"ccm-code", "ccm-work"})

    @unittest.skipUnless(sys.version_info >= (3, 11), "local config requires tomllib")
    def test_project_config(self):
        from unittest.mock import patch
        run("git", "init", "-q", cwd=self.project, env=self.env)
        config = self.project / ".codex/config.toml"
        config.parent.mkdir()
        original = '# keep\n[plugins."ccm-work@cc-openai"]\nenabled = false\n'
        config.write_text(original)
        args = ("--project", self.project, "ccm-work", "ccm-code")
        with (patch("install.refresh_local", return_value=([], [])) as refresh,
              patch("shutil.which", return_value="codex")):
            self.installer(self.market, *args, "--dry-run")
            self.assertEqual(config.read_text(), original)
            self.assertIn(".codex/", run("git", "status", "--short", cwd=self.project, env=self.env))
            refresh.assert_not_called()
            self.installer(self.market, *args)
            refresh.assert_called_once_with(self.project.resolve(), ["ccm-code"], self.market)
            saved = config.read_text()
            self.assertTrue(saved.startswith(original))
            self.assertEqual(saved.count("ccm-work@cc-openai"), 1)
            self.installer(self.market, "--update", "--project", self.project)
            refresh.assert_called_with(self.project.resolve(), ["ccm-code"], self.market)
            self.assertEqual(saved, config.read_text())
            self.assertFalse(run("git", "status", "--short", cwd=self.project, env=self.env))
            config.write_text('[marketplaces.cc-openai]\nsource = "other"\n')
            with self.assertRaisesRegex(SystemExit, "Another cc-openai"):
                self.installer(self.market, *args)
            run("git", "add", "-f", ".codex/config.toml", cwd=self.project, env=self.env)
            with self.assertRaisesRegex(SystemExit, "tracked"):
                self.installer(self.market, *args)
            self.assertEqual(config.read_text(), '[marketplaces.cc-openai]\nsource = "other"\n')

    @unittest.skipUnless(shutil.which("codex") and sys.version_info >= (3, 11), "Codex CLI and Python 3.11+")
    def test_local_install_and_update(self):
        one, two = self.project / "project one", self.project / "project two"
        for folder in (one, two):
            folder.mkdir()
            run("git", "init", "-q", cwd=folder, env=self.env)
        profile = self.project / "profile/config.toml"
        trust = "".join(f'[projects.{json.dumps(str(p.resolve()))}]\ntrust_level = "trusted"\n'
                        for p in (one, two))
        profile.write_text(trust)
        with ZipFile(self.market / f"{MARKETPLACE}.zip") as archive:
            archive.extractall(self.project / "local marketplace")
        market = self.project / "local marketplace" / MARKETPLACE
        config = one / ".codex/config.toml"

        def local(*args):
            run(sys.executable, "-I", market / "install.py", "--scope", "local", "--project", one, *args,
                cwd=self.project, env=self.env)

        def installed(cwd):
            result = run("codex", "plugin", "list", "--marketplace", MARKETPLACE, "--json",
                         cwd=cwd, env=self.env)
            return {p["name"]: p["version"] for p in json.loads(result)["installed"] if p["enabled"]}

        local("--all", "--dry-run")
        self.assertFalse(config.exists())
        local("ccm-work")
        self.assertEqual(set(installed(one)), {"ccm-work"})
        manifest = market / "plugins/ccm-work/plugin.json"
        data = json.loads(manifest.read_text())
        data["version"] = "9.9.9"
        manifest.write_text(json.dumps(data))
        skill = market / "plugins/ccm-work/skills" / LISTINGS["testing"][0] / "SKILL.md"
        skill.write_text(skill.read_text() + "\nUpdated fixture.\n")
        local("--update")
        self.assertEqual(installed(one), {"ccm-work": "9.9.9"})
        local("--all")
        saved = config.read_text()
        local("--all")
        self.assertEqual(config.read_text(), saved)
        self.assertFalse(run("git", "status", "--short", cwd=one, env=self.env))
        self.assertEqual(set(installed(one)), set(PLUGINS))
        self.check_discovery(one)
        self.assertEqual(installed(two), {})
        self.check_discovery(two, empty=True)
        self.installer(market, "--scope", "user", "--update")
        self.assertEqual(profile.read_text(), trust)
        source, = re.findall(r"(?s)\[marketplaces.*?\n\n", saved)
        config.write_text(source + table("code-review", True) + table("brain", False) + table("command-guard", True))
        local("--update")
        self.assertEqual(set(installed(one)), {"ccm-code"})
        self.assertEqual(config.read_text().count("@cc-openai"), 2)

    @unittest.skipUnless(sys.version_info >= (3, 11), "local config requires tomllib")
    def test_local_uninstall(self):
        run("git", "init", "-q", cwd=self.project, env=self.env)
        config = self.project / ".codex/config.toml"
        config.parent.mkdir()
        untouched = (b'# preserve comments and CRLF\r\n[plugins."testing@other"]\r\nenabled = true\r\n'
                     b'[plugins."other@cc-openai-plus"]\r\nenabled = true\r\n'
                     b'[plugins."testing@cc-openai"]\r\nenabled = false\r\n')
        old = b"""[plugins.'retired@cc-openai']\r\nenabled = true\r\n"""
        after = b'[marketplaces.other]\r\nsource = "/unrelated"\r\n'
        config.write_bytes(untouched + old + after)
        args = ("--uninstall", "--project", self.project)
        self.installer(self.market, *args, "--dry-run")
        self.assertEqual(config.read_bytes(), untouched + old + after)
        self.installer(self.market, *args)
        self.assertEqual(config.read_bytes(), untouched + after)
        self.installer(self.market, *args)
        self.assertEqual(config.read_bytes(), untouched + after)
        unsupported = 'plugins = { "testing@cc-openai" = { enabled = true } }\n'
        config.write_text(unsupported)
        with self.assertRaisesRegex(SystemExit, "TOML layout"):
            self.installer(self.market, *args)
        self.assertEqual(config.read_text(), unsupported)
        with self.assertRaises(SystemExit):
            self.installer(self.market, "--uninstall", "--scope", "user")

    @unittest.skipUnless(shutil.which("codex") and sys.version_info >= (3, 11), "Codex CLI and Python 3.11+")
    def test_personal_skill(self):
        from install import GITHUB, market_table

        def register():
            run(sys.executable, "-B", Path(__file__).resolve().with_name("build.py"), "--register-skill",
                cwd=self.project, env=self.env)

        def command(*args, cwd, expected=0):
            return run(sys.executable, "-I", script, "--github", "--scope", "local", *args,
                       cwd=cwd, env=self.env, expected=expected)

        def publish_fixture():
            run("git", "add", "-f", "--", ".", cwd=upstream, env=self.env)
            run("git", "-c", "user.name=Fixture", "-c", "user.email=fixture@example.org",
                "commit", "-qm", "Release", cwd=upstream, env=self.env)

        app, other, upstream = (self.project / n for n in ("app", "other", "test upstream"))
        for folder in (app, other):
            folder.mkdir()
            run("git", "init", "-q", cwd=folder, env=self.env)
        profile = self.project / "profile/config.toml"
        trust = "".join(f'[projects.{json.dumps(str(p.resolve()))}]\ntrust_level = "trusted"\n'
                        for p in (app, other))
        profile.write_text(trust)
        register()
        register()
        script = self.project / ".agents/skills/all-plugins/scripts/install.py"
        legacy = self.project / ".local/share" / MARKETPLACE
        self.assertFalse(legacy.exists())
        self.assertFalse((app / ".codex").exists())
        self.check_discovery(app, empty=True, personal=True)

        # Codex performs a real Git refresh against two releases. Disallow every
        # other Git transport so this fixture cannot hit the public repository.
        build(upstream, archives=False)
        self.assertEqual(script.read_bytes(), (upstream / "skills/all-plugins/scripts/install.py").read_bytes())
        self.assertFalse(list(upstream.rglob("*.zip")))
        run("git", "init", "-q", "-b", GITHUB["ref"], cwd=upstream, env=self.env)
        run("git", "config", "--global", f"url.{upstream.as_uri()}.insteadOf", GITHUB["source"],
            cwd=self.project, env=self.env)
        self.env["GIT_ALLOW_PROTOCOL"] = "file"
        index = upstream / ".agents/plugins/marketplace.json"
        full = json.loads(index.read_text())
        index.write_text(json.dumps(dict(full, plugins=full["plugins"][:1])))
        publish_fixture()
        command("--all", "--dry-run", cwd=app)
        self.assertFalse((app / ".codex").exists())
        command("--all", cwd=app)
        config = app / ".codex/config.toml"
        saved = config.read_text()
        self.assertIn(market_table(GITHUB), saved)
        self.assertEqual(saved.count("@cc-openai"), 1)
        command("--update", cwd=app)  # The Git ref is unchanged.

        name = full["plugins"][0]["name"]
        manifest = upstream / "plugins" / name / "plugin.json"
        manifest.write_text(json.dumps(dict(json.loads(manifest.read_text()), version="9.9.9")))
        index.write_text(json.dumps(full))
        publish_fixture()
        command("--update", cwd=app)
        self.assertEqual(saved, config.read_text())
        report = run("codex", "plugin", "list", "--marketplace", MARKETPLACE, "--json",
                     cwd=app, env=self.env)
        self.assertEqual([(p["name"], p["version"]) for p in json.loads(report)["installed"]], [(name, "9.9.9")])
        command("--all", cwd=app)
        self.check_discovery(app, personal=True)
        self.check_discovery(other, empty=True, personal=True)

        # Move the earlier generated personal source to GitHub on request.
        config2 = other / ".codex/config.toml"
        config2.parent.mkdir()
        old = "# keep\n" + market_table({"source_type": "local", "source": str(legacy)}) + "\n"
        config2.write_text(old)
        command("--all", "--dry-run", cwd=other)
        self.assertEqual(config2.read_text(), old)
        command("--all", cwd=other)
        second = config2.read_text()
        self.assertIn("# keep\n" + market_table(GITHUB), second)
        self.assertNotIn(str(legacy), second)

        # A real Git update must flag stale entries, even with an existing cached copy.
        index.write_text(json.dumps(dict(full, plugins=full["plugins"][1:])))
        (upstream / "plugins" / name).rename(self.project / "retired")
        publish_fixture()
        before = config.read_bytes()
        command("--update", cwd=app, expected=1)
        self.assertIn(name + "@cc-openai", command("--remove-retired", "--dry-run", cwd=app))
        self.assertEqual(config.read_bytes(), before)
        command("--remove-retired", cwd=app)
        self.assertNotIn(name + "@cc-openai", config.read_text())
        self.assertEqual(config.read_text().count("@cc-openai"), len(PLUGINS) - 1)
        command("--update", cwd=app)
        self.assertEqual(config2.read_text(), second)

        index.write_text(json.dumps(full))
        (self.project / "retired").rename(upstream / "plugins" / name)
        publish_fixture()
        command("--update", cwd=other)
        upstream.rename(self.project / "offline")
        command("--update", cwd=other, expected=1)
        command("--uninstall", cwd=app)
        self.assertNotIn("@cc-openai", config.read_text())
        self.check_discovery(app, empty=True, personal=True)
        self.check_discovery(other, personal=True)
        self.assertEqual(config2.read_text(), second)
        self.assertEqual(profile.read_text(), trust)

    @unittest.skipUnless(sys.version_info >= (3, 11), "local config requires tomllib")
    def test_retired_local(self):
        from unittest.mock import patch
        run("git", "init", "-q", cwd=self.project, env=self.env)
        config = self.project / ".codex/config.toml"
        config.parent.mkdir()
        keep = ('[plugins."ccm-guard@cc-openai"]\nenabled = true\n'
                '[plugins."old@other"]\nenabled = true\n'
                '[plugins."disabled@cc-openai"]\nenabled = false\n')
        old = '[plugins."old@cc-openai"]\nenabled = true\n'
        config.write_text(keep + old)
        args = ("--project", self.project)
        with patch("shutil.which", return_value="codex"), patch("install.refresh_local") as refresh:
            for mode in ("--update", "--all"):
                with self.assertRaisesRegex(SystemExit, "old@cc-openai"):
                    self.installer(self.market, mode, *args)
            self.installer(self.market, "--remove-retired", *args, "--dry-run")
            self.assertEqual(config.read_text(), keep + old)
            self.installer(self.market, "--remove-retired", *args)
            self.assertEqual(config.read_text(), keep)
            self.installer(self.market, "--remove-retired", *args)
            self.assertEqual(config.read_text(), keep)
            refresh.assert_not_called()
            with self.assertRaises(SystemExit):
                self.installer(self.market, "--remove-retired", "--scope", "user")
            config.write_text(old)
            with self.assertRaisesRegex(SystemExit, "old@cc-openai"):
                self.installer(self.market, "--update", *args)
            self.assertEqual(config.read_text(), old)
            config.write_text(keep + table("candor", False) + table("code-review", True))
            self.installer(self.market, "--remove-retired", *args)
            self.assertEqual(config.read_text(), keep + table("candor", False))

    def move(self, text, *args):
        """Run a local action on this project config. Return the output lines and the new text."""
        import install
        from contextlib import redirect_stdout
        from io import StringIO
        from unittest.mock import patch
        config = self.project / ".codex/config.toml"
        if not config.parent.exists():
            run("git", "init", "-q", cwd=self.project, env=self.env)
            config.parent.mkdir()
        config.write_bytes(text.encode())
        out = StringIO()
        with (patch("shutil.which", return_value="codex"), redirect_stdout(out),
              patch("install.refresh_local", return_value=([], [])) as refresh,
              patch("install.write_config", wraps=install.write_config) as save):
            self.installer(self.market, *args, "--project", self.project)
        self.assertLessEqual(save.call_count, 1)
        self.refreshed = refresh.call_args[0][1] if refresh.called else None
        return out.getvalue().splitlines(), config.read_bytes().decode()

    @unittest.skipUnless(sys.version_info >= (3, 11), "local config requires tomllib")
    def test_move_old_names(self):
        import tomllib
        keep = ('# mine\r\n[marketplaces.other]\r\nsource = "/unrelated"\r\n'
                '[plugins."code-review@other"]\r\nenabled = true # theirs\r\n'
                '[plugins."security@cc-openai-plus"]\r\nenabled = false\r\n')
        both = "moved: code-review, security → ccm-code"
        one = "moved: code-review → ccm-code"
        gone = "removed: command-guard, it has no successor"
        for label, before, lines, after, refreshed in [
            ("any on", table("security", False) + table("code-review", True), [both], {"ccm-code": True}, ["ccm-code"]),
            ("all off", table("code-review", False) + table("security", False), [both], {"ccm-code": False}, None),
            ("no enabled key", '[plugins."code-review@cc-openai"]\n', [one], {"ccm-code": True}, ["ccm-code"]),
            ("two groups", table("brain", False) + table("code-review", True),
             ["moved: brain → ccm-work", one], {"ccm-work": False, "ccm-code": True}, ["ccm-code"]),
            ("new one on, old one on", table("ccm-code", True) + table("code-review", True),
             [one], {"ccm-code": True}, ["ccm-code"]),
            ("new one on, old one off", table("code-review", False) + table("ccm-code", True),
             [one], {"ccm-code": True}, ["ccm-code"]),
            ("new one off, old one off", table("ccm-code", False) + table("code-review", False),
             [one], {"ccm-code": False}, None),
            ("new one off, old one on", table("ccm-code", False) + table("code-review", True),
             [one], {"ccm-code": True}, ["ccm-code"]),
            ("no successor", table("command-guard", True), [gone], {}, None),
            ("no successor, off", table("command-guard", False) + table("code-review", True),
             [one, gone], {"ccm-code": True}, ["ccm-code"]),
        ]:
            with self.subTest(label):
                out, text = self.move(keep + before, "--update")
                self.assertEqual([line for line in out if line.startswith(("moved:", "removed:"))], lines)
                self.assertTrue(text.startswith(keep))
                ours = {name: value["enabled"] for name, value in tomllib.loads(text)["plugins"].items()
                        if name.endswith("@cc-openai")}
                self.assertEqual(ours, {f"{name}@cc-openai": on for name, on in after.items()})
                self.assertEqual(self.refreshed, refreshed)

    @unittest.skipUnless(sys.version_info >= (3, 11), "local config requires tomllib")
    def test_move_all_and_repeat(self):
        import tomllib
        old = table("code-review", False) + table("brain", True) + table("testing", False) + table("command-guard", True)
        for mode, after in [("--update", {"ccm-code": False, "ccm-work": True}),
                            ("--all", {"ccm-code": False, "ccm-work": True, "ccm-design": True, "ccm-guard": True})]:
            with self.subTest(mode):
                preview, text = self.move(old, mode, "--dry-run")
                self.assertEqual(text, old)
                self.assertIsNone(self.refreshed)
                out, text = self.move(old, mode)
                self.assertEqual(preview, out[:-1])
                self.assertIn("moved: brain, testing → ccm-work", out)
                self.assertIn("removed: command-guard, it has no successor", out)
                plugins = tomllib.loads(text)["plugins"]
                self.assertEqual(plugins, {f"{name}@cc-openai": {"enabled": on} for name, on in after.items()})
                self.assertCountEqual(self.refreshed, [name for name, on in after.items() if on])
                for again in ("--update", mode):
                    out, second = self.move(text, again)
                    self.assertEqual(second, text)
                    self.assertNotRegex("\n".join(out), "moved:|removed:")

    @unittest.skipUnless(sys.version_info >= (3, 11), "local config requires tomllib")
    def test_move_reads_the_account(self):
        import tomllib
        account = self.project / "profile/config.toml"
        off, on = table("security", False), table("security", True)
        review, no_key = table("code-review", True), '[plugins."security@cc-openai"]\n'
        moved = "moved: security → ccm-code"

        def kept(name):
            return (f"kept off here: {name}, still installed for your account. "
                    "The next --update after your account has moved removes what was kept.")

        def still(name):
            return (f"still running here from your account: {name}. "
                    "--update --scope user prints the commands that move your account.")

        def ours(text):
            return {name.removesuffix("@cc-openai"): entry["enabled"]
                    for name, entry in tomllib.loads(text).get("plugins", {}).items()}

        for label, user, before, lines, after in [
            ("off here, two on for the account", on + review, off,
             [moved, kept("security"), still("code-review")], {"security": False, "ccm-code": True}),
            ("off here, another one on for the account", review, off, [moved, still("code-review")], {"ccm-code": True}),
            ("off here, the only one of the account", on, off,
             [moved, kept("security")], {"security": False, "ccm-code": False}),
            ("off in both", off, off, [moved, kept("security")], {"security": False, "ccm-code": False}),
            ("on here, off for the account", off, on, [moved], {"ccm-code": True}),
            ("on in both", on, on, [moved, still("security")], {"ccm-code": True}),
            ("no enabled key here, off for the account", off, no_key, [moved], {"ccm-code": False}),
            ("no enabled key for the account", no_key, review,
             ["moved: code-review → ccm-code", still("security")], {"ccm-code": True}),
            ("a group without an entry here", table("brain", True), on, [moved], {"ccm-code": True}),
            ("no successor, off here", table("command-guard", True), table("command-guard", False) + on,
             [moved, kept("command-guard")], {"command-guard": False, "ccm-code": True}),
            ("no successor, on in both", table("command-guard", True), table("command-guard", True),
             ["removed: command-guard, it has no successor", still("command-guard")], {}),
            ("the new one turned off here after the move", on + review, off + table("ccm-code", False),
             [kept("security"), still("code-review")], {"security": False, "ccm-code": False}),
        ]:
            with self.subTest(label):
                account.write_text(user)
                self.assertEqual(self.move(before, "--update", "--dry-run")[1], before)
                out, text = self.move(before, "--update")
                self.assertEqual([line for line in out if line.startswith(("moved", "removed", "kept", "still"))], lines)
                self.assertEqual(ours(text), after)
                self.assertEqual(self.refreshed, ["ccm-code"] if after.get("ccm-code") else None)
                self.assertEqual(self.move(text, "--update")[1], text)
                self.assertEqual(account.read_text(), user)
                account.write_text(table("ccm-code", True))
                text = self.move(text, "--update")[1]
                self.assertEqual(ours(text), {name: state for name, state in after.items() if name in PLUGINS})
                self.assertEqual(self.move(text, "--update")[1], text)
        account.write_text(on + review)
        _, text = self.move(off, "--all")
        self.assertEqual(ours(text), {"security": False, **dict.fromkeys(PLUGINS, True)})
        self.assertEqual(self.move(text, "--all")[1], text)
        for action in ("--uninstall", "--remove-retired"):
            self.assertEqual(self.move(off + review, action)[1], off)

    @unittest.skipUnless(sys.version_info >= (3, 11), "local config requires tomllib")
    def test_update_without_enabled_key(self):
        text = '[plugins."ccm-code@cc-openai"]\n'
        out, after = self.move(text, "--update")
        self.assertIn(f"Local selection for {self.project.resolve()}: ccm-code", out)
        self.assertTrue(after.startswith(text))
        self.assertEqual(self.refreshed, ["ccm-code"])

    @unittest.skipUnless(sys.version_info >= (3, 11), "local config requires tomllib")
    def test_update_from_a_release_with_the_old_names(self):
        import tomllib
        from install import INDEX
        self.market = self.project / "release"
        for path, content in [
            (INDEX, {"name": MARKETPLACE, "plugins": [
                {"name": "code-review", "source": {"source": "local", "path": "./plugins/code-review"}}]}),
            ("plugins/code-review/plugin.json", {"name": "code-review"}),
        ]:
            file = self.market / path
            file.parent.mkdir(parents=True)
            file.write_text(json.dumps(content))
        _, text = self.move(table("code-review", True), "--update")
        self.assertEqual(tomllib.loads(text)["plugins"], {"code-review@cc-openai": {"enabled": True}})
        self.assertEqual(self.refreshed, ["code-review"])

    @unittest.skipUnless(sys.version_info >= (3, 11), "local config requires tomllib")
    def test_move_refusals(self):
        old = table("code-review", True)
        config = self.project / ".codex/config.toml"

        def refused(text, reason, *args):
            with self.subTest(reason=reason, args=args), self.assertRaisesRegex(SystemExit, reason):
                self.move(text, *args)
            self.assertEqual(config.read_bytes().decode(), text)

        for mode in ("--update", "--all"):
            for layout in ('plugins = { "code-review@cc-openai" = { enabled = true } }\n',
                           '[plugins]\n"code-review@cc-openai" = { enabled = true }\n',
                           '[plugins]\n"code-review@cc-openai".enabled = true\n',
                           old + '[plugins."code-review@cc-openai".extra]\nkey = 1\n',
                           table("ccm-code", False) + "extra = 1\n" + old):
                refused(layout, "Unsupported project TOML layout. No changes made", mode)
            refused(old + table("unknown", True), "may still run: unknown@cc-openai. Project settings unchanged", mode)
            codex = self.project / "bin/codex"
            codex.parent.mkdir(exist_ok=True)
            codex.write_text("#!/bin/sh\necho offline >&2\nexit 1\n")
            codex.chmod(0o755)
            path, self.env["PATH"] = self.env["PATH"], f"{codex.parent}{os.pathsep}{self.env['PATH']}"
            refused(old, "GitHub refresh failed. Project unchanged.\noffline", mode, "--github")
            self.env["PATH"] = path
        run("git", "add", "-f", ".codex/config.toml", cwd=self.project, env=self.env)
        refused(old, "is tracked", "--update")
        run("git", "rm", "-q", "--cached", ".codex/config.toml", cwd=self.project, env=self.env)
        real = self.project / "real.toml"
        config.rename(real)
        config.symlink_to(real)
        refused(old, "Refusing to edit a linked config", "--update")

    @unittest.skipUnless(shutil.which("codex") and sys.version_info >= (3, 11), "Codex CLI and Python 3.11+")
    def test_move_user_scope(self):
        from contextlib import redirect_stdout
        from io import StringIO
        run("codex", "plugin", "marketplace", "add", self.market, cwd=self.project, env=self.env)
        profile = self.project / "profile/config.toml"
        profile.write_text(profile.read_text() + "\n" + table("code-review", True) + table("security", False)
                           + table("brain", False) + table("command-guard", True))
        saved = profile.read_bytes()
        for extra in ([], ["--dry-run"]):
            out = StringIO()
            with redirect_stdout(out):
                self.installer(self.market, "--scope", "user", "--update", *extra)
            said = "Old plugins are installed. Nothing changed. Run these commands to move your account."
            self.assertIn(said, out.getvalue())
            self.assertIn("`codex plugin marketplace upgrade cc-openai`", out.getvalue())
            self.assertNotIn("--update", out.getvalue())
            self.assertNotIn("User selection:", out.getvalue())
            for doc in ("README.md", "INSTALL.md", "MARKETPLACE.md"):
                self.assertIn(said, Path(__file__).with_name(doc).read_text())
            commands = [line.split() for line in out.getvalue().splitlines() if line.startswith("codex ")]
            self.assertEqual([" ".join(command[2:]) for command in commands],
                             ["remove brain@cc-openai", "remove code-review@cc-openai", "remove security@cc-openai",
                              "remove command-guard@cc-openai", "add ccm-code@cc-openai"])
            self.assertEqual(profile.read_bytes(), saved)
            self.assertFalse((self.project / "profile/plugins/cache/cc-openai").exists())
        for command in commands:
            run(*command, cwd=self.project, env=self.env)
        self.assertEqual(re.findall(r'"(.+)@cc-openai"\]\nenabled = (\w+)', profile.read_text()), [("ccm-code", "true")])
        self.installer(self.market, "--scope", "user", "--update")

    def test_move_table_matches_renames(self):
        from install import MOVED
        manifest = Path(__file__).resolve().parents[1] / ".claude-plugin/marketplace.json"
        renames = json.loads(manifest.read_text())["renames"]
        self.assertEqual(MOVED, {name: renames[name] for name in [*LISTINGS, "command-guard"]})
        self.assertEqual(MOVED, {**OWNER, "command-guard": None})

    def test_source_independence(self):
        primary = "https://example.invalid/report"
        block = ("CLAIM: Great results\nVERDICT: confirmed\n"
                 f'FETCH: {primary} retrieved 2026-12-16 "a quote"\n'
                 "CORROBORATION: ")
        notes = self.project / "notes.txt"
        for source, expected in [(primary, 1), (primary + "/#title", 1), ("repeat", 1),
                                 ("https://other.invalid/report", 0)]:
            notes.write_text(block + source + "\n")
            self.script("ultra-deep-research", "verdict-lint.sh", notes, expected=expected)
        notes.write_text(block + "https://other.invalid/report\n" + block + primary + "\n")
        self.script("ultra-deep-research", "verdict-lint.sh", notes, expected=1)
        notes.write_text("CLAIM: uncertain\nVERDICT: contested\n")
        self.script("ultra-deep-research", "verdict-lint.sh", notes)

    def test_shell_decisions(self):
        for name, command in [
            ("git-workflow", "git commit -m 'Co-Authored-By: Codex <bot@example.org>'"),
            ("ui-libraries", "npx astryx init"),
            ("ui-libraries", "./bin/npx astryx init"),
            ("ui-libraries", "env /usr/bin/npm exec astryx init"),
            ("stack-scan", "npx skills add o/r --global"),
            ("stack-scan", "npm audit fix --force"),
        ]:
            with self.subTest(name=name, command=command):
                self.assertEqual(self.hook(name, command)[0]["permissionDecision"], "deny")
                self.assertFalse(self.hook(name, "git status"))
        self.assertFalse(self.hook("ui-libraries", "echo ./bin/npx astryx init"))

    def test_native_directory_guard(self):
        (self.project / "ios").mkdir()
        (self.project / "ios/Info.plist").write_text("local")
        (self.project / "package.json").write_text('{"dependencies":{"expo":"~57.0.0"}}')
        self.assertEqual(self.hook("web-dev", "npx expo prebuild")[0]["permissionDecision"], "deny")
        self.assertFalse(self.hook("web-dev", "npx expo prebuild --no-clean"))
        self.assertEqual(self.hook("web-dev", "./bin/npx expo prebuild")[0]["permissionDecision"], "deny")
        self.assertFalse(self.hook("web-dev", "./bin/npx expo prebuild --no-clean"))

    def test_patch_guards(self):
        token = "ghp_" + "ab12" * 10
        for name, file, line in [
            ("testing", "orders.test.js", "it.skip('works', () => {})"),
            ("devops", ".github/workflows/check.yml", "- run: echo ${{ github.event.issue.title }}"),
            ("secret-scanning", "key.txt", token),
        ]:
            patch = ("*** Begin Patch\n*** Add File: readme.txt\n+ok\n"
                     f"*** Add File: {file}\n+{line}\n*** End Patch")
            with self.subTest(name=name):
                replies = self.hook(name, patch, "apply_patch")
                self.assertEqual(replies[0]["permissionDecision"], "deny")
                self.assertNotIn(token, str(replies))
                self.assertFalse(self.hook(name, patch.replace(line, "safe"), "apply_patch"))
        removal = f"*** Begin Patch\n*** Update File: key.txt\n@@\n-{token}\n+safe\n*** End Patch"
        self.assertFalse(self.hook("secret-scanning", removal, "apply_patch"))
        (self.project / "test.txt").write_text(token)
        result = self.script("secret-scanning", "scan-range.sh", "test.txt", expected=1)
        self.assertNotIn(token, result)
        self.assertIn("GitHub", result)
        run("git", "init", "-q", cwd=self.project, env=self.env)
        run("git", "add", "test.txt", cwd=self.project, env=self.env)
        self.assertEqual(self.hook("secret-scanning", "git commit -m fixture")[0]["permissionDecision"], "deny")

    def test_insert_under_existing_workflow_trigger(self):
        path = self.project / ".github/workflows/base.yml"
        path.parent.mkdir(parents=True)
        before = "on: pull_request_target\njobs:\n  test:\n    steps:\n      - uses: actions/checkout@v4\n"
        path.write_text(before)
        patch = ("*** Begin Patch\n*** Update File: .github/workflows/base.yml\n@@\n"
                 "       - uses: actions/checkout@v4\n+        with:\n"
                 "+          ref: ${{ github.event.pull_request.head.sha }}\n*** End Patch")
        self.assertEqual(self.hook("devops", patch, "apply_patch")[0]["permissionDecision"], "deny")
        self.assertFalse(self.hook("devops", patch.replace("head.sha", "base.sha"), "apply_patch"))
        path.write_text(before.replace("pull_request_target", "pull_request"))
        self.assertFalse(self.hook("devops", patch, "apply_patch"))
        # Removing the trigger in an earlier hunk must also count.
        path.write_text(before)
        safe = patch.replace("@@\n", "@@\n-on: pull_request_target\n+on: push\n@@\n")
        self.assertFalse(self.hook("devops", safe, "apply_patch"))

    def test_context_hooks(self):
        index = self.project / ".cc-artifacts/brain/INDEX.md"
        index.parent.mkdir(parents=True)
        index.write_text("area: orders\n" * 80)
        self.assertEqual(self.hook("brain", event="SessionStart")[0]["additionalContext"].count("area:"), 30)
        patch = "*** Begin Patch\n*** Add File: sql/migration.sql\n+DROP TABLE orders;\n*** End Patch"
        self.assertIn("additionalContext", self.hook("database", patch, "apply_patch")[0])
        change = "*** Begin Patch\n*** Add File: page.js\n+const v = eval(input)\n*** End Patch"
        self.assertIn("additionalContext", self.hook("security", change, "apply_patch", "PostToolUse")[0])

    def test_first_interpreter_write(self):
        # The scanners intentionally skip the user's home directory.
        self.env["HOME"] = self.env["CODEX_HOME"]
        run("git", "init", "-q", cwd=self.project, env=self.env)
        command = "python3 fixture.py"
        (self.project / "older.js").write_text("eval(previous)")
        plugins = ("security", "secret-scanning")
        for name in plugins:
            self.assertFalse(self.hook(name, command))
        token = "ghp_" + "ab12" * 10
        (self.project / "generated.txt").write_text(token)
        (self.project / "widget.js").write_text("const v = eval(input)")
        for name, filename in zip(plugins, ("widget.js", "generated.txt")):
            with self.subTest(name=name):
                notes = self.hook(name, command, event="PostToolUse")
                self.assertTrue(notes, "no warning on the first command")
                self.assertIn(filename, notes[0]["additionalContext"])
                self.assertNotIn("older.js", str(notes))
                self.assertNotIn(token, str(notes))

    def test_design_status_leaves_no_project_files(self):
        run("git", "init", "-q", cwd=self.project, env=self.env)
        before = set(self.project.iterdir())
        self.assertIn("server:", self.script("design-kit", "dk.sh", "status"))
        self.assertEqual(before, set(self.project.iterdir()))

    def test_design_and_stack(self):
        (self.project / "outline.md").write_text("# Budget\n\n## Costs fell\n- Hosting fell by 5%\n")
        self.script("design-kit", "deck-build.py", "outline.md", "--out", "deck.html")
        self.assertIn("Costs fell", (self.project / "deck.html").read_text())
        example = self.skill("design-kit") / "skills/design/references/spec-format.md"
        board = example.read_text().split("```json\n")[1].split("```")[0]
        (self.project / "board.json").write_text(board)
        self.script("design-kit", "board-build.py", "board.json", "--out", "board.html")
        self.assertIn("Invoice inbox", (self.project / "board.html").read_text())
        (self.project / "package.json").write_text('{"dependencies":{"react":"^19.0.0"}}')
        self.assertIn("react", self.script("stack-scan", "scan.sh", "."))

    @unittest.skipUnless(shutil.which("node"), "needs Node")
    def test_motion_and_reuse(self):
        self.script("craft-layer", "motion-kit.mjs", "add", "counter", "--dest", "lib/motion", "--adapter", "react")
        self.assertTrue((self.project / "lib/motion/react/Counter.tsx").is_file())
        card = ('<section className="rounded-lg border p-4 shadow"><header><h2>{title}</h2><p>{note}</p></header>'
                '<footer><button className="btn">Open</button><span>{count}</span></footer></section>')
        for page in ("Clients", "Orders", "Quotes"):
            (self.project / f"{page}.jsx").write_text(
                f"export function {page}({{ title, note, count }}) {{\n  return (<main><h1>{page}</h1>{card}</main>)\n}}\n")
        (self.project / "app.css").write_text(".a { transition: opacity 230ms ease-out }\n.b { transition: opacity 260ms ease }\n")
        (self.project / "package.json").write_text('{"dependencies":{"react":"^19.0.0"}}')
        found = json.loads(self.script("ui-ux", "component-reuse.mjs", ".", "--json"))
        self.assertIn("Quotes.jsx", json.dumps(found["duplicates"]))
        self.assertIn("230", self.script("craft-layer", "motion-tokens.mjs", "."))
        guide = (self.skill("ui-ux") / "references/component-api.md").read_text()
        for heading in ("## When to extract", "Reuse or extend", "## Rules", "## Side by side"):
            self.assertIn(heading, guide)

    def test_branch_state_and_combination(self):
        def git(*args):
            return run("git", "-c", "user.name=t", "-c", "user.email=t@example.org", *args, cwd=self.project, env=self.env)
        git("init", "-q", "-b", "main")
        (self.project / ".gitignore").write_text("profile/\n")
        git("add", ".gitignore")
        git("commit", "-qm", "start")
        for name in ("one", "two"):
            git("switch", "-qc", name, "main")
            (self.project / f"{name}.txt").write_text(name)
            git("add", f"{name}.txt")
            git("commit", "-qm", name)
        self.env.update(GIT_AUTHOR_NAME="t", GIT_AUTHOR_EMAIL="t@example.org",
                        GIT_COMMITTER_NAME="t", GIT_COMMITTER_EMAIL="t@example.org")
        self.script("git-workflow", "combine-branches.sh", "--base", "main", "--into", "both", "one", "two")
        self.assertTrue((self.project / "one.txt").is_file() and (self.project / "two.txt").is_file())
        (self.project / "note.txt").write_text("left over")
        self.assertIn("note.txt", self.script("git-workflow", "where-we-stand.sh", expected=1))

    def test_stack_runtime_probes_are_opt_in(self):
        launcher = self.project / "php"
        launcher.write_text("#!/bin/sh\necho 8.4 > invoked\necho 8.4\n")
        launcher.chmod(0o755)
        self.env["PATH"] = str(self.project) + os.pathsep + self.env["PATH"]
        (self.project / "composer.json").write_text('{"require":{"php":"^8.2"}}')
        self.assertIn("not probed", self.script("stack-scan", "scan.sh", "."))
        self.assertFalse((self.project / "invoked").exists())
        self.env["CC_SCAN_RUNTIMES"] = "1"
        self.assertIn("8.4", self.script("stack-scan", "scan.sh", "."))
        self.assertTrue((self.project / "invoked").exists())

    def test_handoff(self):
        guide = (self.skill("taskmaster") / "references/cards.md").read_text()
        card = guide.split("```markdown\n")[1].split("```")[0]
        (self.project / "src").mkdir()
        (self.project / "src/expire.ts").write_text("\n" * 15)
        (self.project / "01-renewal.md").write_text(card)
        index = "00-INDEX.md"
        (self.project / index).write_text(
            "| Card | Title | Status |\n|---|---|---|\n| 01 | Renewal | pending |\n\n"
            "## Coverage\n\n| Success criterion | Covered by |\n|---|---|\n| C1. Renewal | 01 |\n")
        for lint in ["card-shape", "card-paths", "verify-teeth"]:
            self.script("taskmaster", lint + "-lint.sh", "--card", "01-renewal.md")
        self.script("taskmaster", "card-set-lint.sh", "--dir", ".")
        self.script("taskmaster", "index-lint.sh", "--index", index)
        spec = self.project / "spec.md"
        spec.write_text("## Success criteria\nC1. Renewal\nC2. Sign in\n")
        missing = self.script("task-runner", "coverage_ids.py", spec, index, expected=1)
        self.assertIn("C2", missing)
        spec.write_text("## Success criteria\nC1. Renewal\n")
        self.script("taskmaster", "coverage_ids.py", spec, index)
        good = (self.project / index).read_text()
        for bad in ("| C1. Renewal | 02 |", "| C1. Renewal | |", "| C1-C2. Renewal | 01 |",
                    "| C1. Renewal | 01 |\n| C1. Duplicate | 01 |"):
            (self.project / index).write_text(good.replace("| C1. Renewal | 01 |", bad))
            self.script("task-runner", "coverage_ids.py", spec, index, expected=1)
        (self.project / index).write_text(good)
        self.script("task-runner", "plan-overlap.sh", "--dir", ".")
        self.script("task-runner", "coverage-close.sh", "--index", index, expected=1)
        self.script("task-runner", "card-status.sh", "--index", index, "--card", "01", "--to", "done")
        self.script("task-runner", "coverage-close.sh", "--index", index)

    def test_roadmap(self):
        def git(*args):
            return run("git", *args, cwd=self.project, env=self.env).strip()
        git("init", "-q", "-b", "work")
        git("-c", "user.name=Test", "-c", "user.email=test@example.org", "commit", "--allow-empty", "-m", "base")
        revision = git("rev-parse", "HEAD")
        original = dict(kind="tests", milestone="m1", revision=revision, outcome="pass",
                        command="run tests", exit_code=0, passed=1, failed=0, skipped=0)
        item = dict(id="m1", status="done", depends=[], branch="work", acceptance="works",
                    revision=revision)

        def proof(data):
            raw = json.dumps(data) if isinstance(data, dict) else data
            (self.project / "log").write_text(raw)
            item["evidence"] = {"log": hashlib.sha256(raw.encode()).hexdigest()}

        proof(original)
        goal = dict(goal="ship", milestones=[item, dict(id="m2", status="queued", depends=["m1"],
                                                        branch="next", acceptance="integrates")])
        path = self.project / "roadmap.json"
        path.write_text(json.dumps(goal))
        self.assertIn("m2\tready", self.script("overseer", "roadmap.py", path))
        independent = dict(id="m3", status="queued", depends=[], branch="docs", acceptance="readable")
        goal["milestones"].append(independent)
        path.write_text(json.dumps(goal))
        (self.project / "log").write_text("different")
        result = self.script("overseer", "roadmap.py", path, expected=1)
        for state in ("m1\treview", "m2\twaiting", "m3\tready"):
            self.assertIn(state, result)
        for invalid in ("FAILED: 0 passed 1 failed", dict(original, exit_code=1), dict(original, passed=0),
                        dict(original, failed=1), dict(original, skipped=1), dict(original, passed=True),
                        dict(original, revision="wrong"), dict(original, outcome="fail"),
                        dict(original, kind="manual", observed="")):
            proof(invalid)
            path.write_text(json.dumps(goal))
            states = self.script("overseer", "roadmap.py", path, expected=1)
            self.assertIn("m1\treview", states)
            self.assertIn("m2\twaiting", states)
            self.assertIn("m3\tready", states)
        proof(dict(kind="manual", milestone="m1", revision=revision,
                   outcome="pass", observed="Rows matched the fixture"))
        path.write_text(json.dumps(goal))
        self.assertIn("m2\tready", self.script("overseer", "roadmap.py", path))
        proof(original)
        goal["milestones"].append(dict(item, id="m4"))
        path.write_text(json.dumps(goal))
        result = self.script("overseer", "roadmap.py", path, expected=1)
        self.assertIn("m4\treview", result)
        self.assertIn("m2\twaiting", result)
        goal["milestones"].pop()
        item["depends"] = ["m2"]
        path.write_text(json.dumps(goal))
        self.assertEqual("", self.script("overseer", "roadmap.py", path, expected=1))


# Each reference file of the 0.1.4 build with its headings. "old => new" marks a heading ccm-* words differently.
SECTIONS = """
audit-deployment/references/compose-init.md
## Evidence before generation
## Version resolution
## Service derivation
## Compose shape
## Verification protocol
## Anti-patterns
audit-deployment/references/devops-practices.md
## CI/CD pipeline
## Kubernetes
## Deploy strategy
## Secrets
## Anti-patterns
audit-deployment/references/docker-best-practices.md
## Layer order is cache strategy
## .dockerignore is first-class
## Multi-stage builds
## Base image choice
## Non-root USER
## HEALTHCHECK
## Secrets never land in layers
## One process per container
## PID 1 and signals
## Compose profiles for optional services
## Resource limits for dev sanity
## EOL base images are vulnerabilities
## Anti-patterns
audit-interface/references/a11y-audit.md
## Core rule
## Semantics first
## First rule of ARIA
## Keyboard
## Focus management
## Contrast (AA)
## Forms
## Status messages (SC 4.1.3)
## Media and images
## Touch and pointer
## Anti-patterns
audit-interface/references/component-api.md
## When to extract
## Rules
### Content travels as children and slots
### The boolean-prop trap
### One style axis is a variant map; different markup is another component
### Pass the rest through, merge the class
### Controlled and uncontrolled
### Compound parts share state through context
### Polymorphism keeps the semantics
### Refs
### Headless logic, styled shell
### Name props for the domain
## Side by side
## Anti-patterns
audit-interface/references/design-tokens.md
## Semantic color tiering
## Wiring tokens to the stack
## Starting a token system
## Anti-patterns
audit-interface/references/motion-best-practices.md
## `prefers-reduced-motion` is a hard rule, not a nice-to-have
## CSS transitions and entry/exit effects
## Scroll-driven animations (CSS, no JS)
## View Transitions API
## Choosing a library
## Common mistakes
audit-interface/references/shadcn-best-practices.md
## You own the code, it isn't a dependency
## Theme via CSS variables, not per-component overrides
## Compose primitives, don't reconfigure through props explosion
## Don't fork the design language per component
## Product screens start from the official recipes
## Common mistakes
audit-interface/references/shadcn-theming.md
## The token inventory
## Pin the format to the installed stack
## Dark mode is a second design, not an inversion
## Applying the theme
## Anti-patterns
audit-interface/references/tailwind-best-practices.md
## Resolve the major from the CSS, not from `package.json` alone
## The v3 answers that land nowhere on v4
## The renames, and which are loud
## Migrating v3 → v4
## RTL: logical utilities, not physical ones
## Anti-patterns
audit-interface/skills/motion-best-practices/references/choreography.md
# Entrance choreography — the defaults that make motion read designed
## Order follows hierarchy, not the DOM
## Stagger numbers
## Distance, opacity, and the fallback rule
## Overlap, proportion, exits
## One easing family
## Reduced motion
audit-interface/skills/shadcn-best-practices/references/bases.md
# Primitive bases: Radix, Base UI, React Aria
## Detect the base; never assume Radix
## What a Radix habit gets wrong on Base UI
## Styling plumbing (Tailwind v4, every base)
## Drawer and Toast differ per base
audit-interface/skills/shadcn-best-practices/references/registries.md
# Third-party shadcn registries: install mechanics
## Three ways a registry resolves
## Look before you write
## Two duplicate-package hazards
## Registries that break the generic rule
## jsrepo, the second copy-in CLI
build-preview/skills/artifact/references/diagrams.md
# Diagram rules
## Which diagram for which question
## SVG rules
## Mermaid fences
## The hand-built SVG fallback
build-preview/skills/artifact/references/page-contract.md
# The page contract
## What a page must have
## What a page may use
## Charts
## Component pages
## Interactions
## Before dk.sh bundle
build-preview/skills/artifact/references/patterns.md
# Artifact patterns
## 1. Walkthrough — a change with reasoning in the margin
## 2. Compare — options side by side
## 3. Dashboard — data the session already pulled
## 4. Checklist — work in progress the reader follows
## 5. Bring-back — a decision returned to the session
## 6. Saved state — what a page keeps between visits
## 7. Live data — values a command refreshes
## Markdown input
## Keep out of every pattern
build-preview/skills/design/references/primitives.md
# Artboard primitives
## Layout
## Navigation
## Content
## Forms and actions
## States
## Play, and notes on the frame
## Type and helpers
build-preview/skills/design/references/spec-format.md
# Board spec format
## JSON
## Markdown
## Flags
build-preview/skills/motion/references/motion-system.md
# Motion system — kinds, stories, cycle and values
## Loading choreography
## Stories
## The cycle (showcase)
## Easing
## Values
## Credits
build-preview/skills/slides/references/outline-format.md
# Outline format — what `deck-build.py` reads
## What the builder enforces (exit 2)
## What it does not enforce
## Theme
## Output
build-preview/skills/system/references/tokens-format.md
# tokens.json — the shape system-extract.py writes
## Groups and types
## Modes (light/dark)
## Provenance
## Aliases
## Names
## What a consumer must tolerate
## components.json — the inventory beside the tokens
check-contract/references/api-design.md
## Resources are nouns
## Status codes: the small honest set
## Errors: RFC 9457, one shape
## Pagination
## Filtering and sorting
## Contract hygiene
## Laravel mapping
## Anti-patterns
check-contract/references/docs-upkeep.md
## Core rule
## The drift catalog — what to check after a change
## Same-change rule
## One fact, one home
## Freshness signals to scan for
## Boundaries
## Anti-patterns
check-contract/references/graphql-grpc.md
## Which paradigm
## GraphQL: the N+1 problem is the default
## GraphQL: authorization at the resolver, not the gateway
## GraphQL: bound the query, shape the errors
## gRPC: the proto is the API
## Anti-patterns
check-framework/references/expo.md
## `newArchEnabled: false` stopped being a remedy
## `npm install` is the wrong installer in a managed project
## EAS Update failures are silent by design
## `app.json` vs `app.config.js` precedence
## `expo-router` forked React Navigation in SDK 56
check-framework/references/nextjs-best-practices.md
## Server Components by default — place client boundaries deliberately
## Request APIs are async — await everything (sync access removed in 16)
## Server actions are public HTTP endpoints
## Route handlers
## Live data: server-sent events, never a socket server in a handler
## Streaming: loading.tsx and Suspense
## Metadata API
## proxy.ts (formerly middleware.ts)
check-framework/references/react-native-best-practices.md
## List virtualization: keyExtractor, getItemLayout, stable renderItem
## Platform-specific code: Platform.select and file splits
## Animated/Reanimated: useNativeDriver's limited scope
## Image sizing and caching
## Minimize JS-to-native crossings
## Common mistakes
## Verify Against Current Docs
check-framework/references/vite-best-practices.md
## Per-version leverage (advise at or below the floor)
## Env security — client bundles are public
## Dep pre-bundling / optimizeDeps
## Code splitting
## base and dev server.proxy
## define pitfalls
## Asset handling
## build.target and browserslist
## SSR
## Library mode
## Plugin order, apply, and HMR
## Anti-patterns
compare-options/references/build-vs-buy.md
## Trigger cues
## Protocol
## When WRITE legitimately wins => ## When WRITE is the one to recommend
## Cost honesty
## Wrap discipline
## Worked micro-example
compare-options/references/pattern-selection.md
## The rule: name the problem first, pattern second
## Problem → pattern map
### Creational
### Structural
### Behavioral
## Look-alikes — same shape, different intent
## The idiom-collapse three
## Anti-patterns to avoid
compare-options/references/rollout-planning.md
## Core rule
## When to plan
## Flag discipline
## Backward compatibility window
## Migration sequencing: expand → migrate → contract
## Exposure stages
## Rollback
## Worked micro-example
## Anti-patterns
compare-options/skills/pattern-selection/references/catalog.md
# Pattern catalog — intent, structure, example
## Creational
### Factory Method
### Abstract Factory
### Builder
### Prototype
### Singleton → Module / DI (do not use the Singleton class)
## Structural
### Adapter
### Bridge
### Composite
### Decorator
### Facade
### Flyweight
### Proxy
## Behavioral
### Chain of Responsibility
### Command
### Interpreter
### Iterator
### Mediator
### Memento
### Observer
### State
### Strategy
### Template Method
### Visitor
## Beyond GoF (worth knowing)
### Repository
### Null Object
### Dependency Injection
develop-laravel/references/inertia-best-practices.md
## Know the version before advising
## Props are the page's contract
## Partial reloads: don't refetch what didn't change
## Forms: useForm is the default
## Shared data: small, lazy, universal
## Laravel starter kits (`laravel new`, Laravel 12+)
## Navigation and redirects
## Anti-patterns
## Major-version deltas
develop-laravel/references/laravel-best-practices.md
## Know the version before advising
## N+1 prevention — eager load, don't lazy load in loops
## Thin controllers — push logic into actions/services
## Authorization — policies and gates, never Blade-only
## Mass assignment — guard model input
## Factories — derive from `$attributes`, not the closure's own draw
## Config/env discipline — `config()`, not `env()`, outside config files
## Migrations — additive-first, honest `down()`, never edit shipped ones
develop-laravel/references/realtime.md
## Pick the transport
## Don't echo the actor's own change back
## One listener per channel, owned by the page
## Missed events: resync after reconnect
## Apply idempotently: id plus version
## Hidden tabs
develop-laravel/skills/laravel-best-practices/references/queue-payloads.md
# Queued job payloads — the worked pair
## Bad → good: hydrated model, non-idempotent handler
direct-interface/references/css-scroll-driven.md
## Two timeline sources
## Reduced-motion gating (mandatory)
direct-interface/references/effect-pipeline.md
## GLSL → TSL port checklist
## Verify the effect
direct-interface/references/interaction-fx.md
## Accessibility (non-negotiable)
## Perf budget
## Anti-patterns
direct-interface/references/kinetic-typography.md
## The kinetic-type decision — does the motion earn its cost?
direct-interface/references/motion-kit.md
# Motion kit
## What each primitive keeps
## Install
## Tokens
direct-interface/references/page-transitions.md
## Decide: does a page transition earn its cost?
## Shared-element choreography
## Unsupported browsers — feature-detect and fall through
## Anti-patterns
direct-interface/references/physics-motion.md
## Decide: does the motion need real physics?
## Driving DOM vs canvas
## Accessibility
## Perf budget
## Anti-patterns
direct-interface/references/product-packages.md
## The sixth question, and why this layer has one motion does not
## The capability areas
## Anti-patterns
direct-interface/references/render-kit.md
# Render kit
## Set up
## A scene script
## Layers that move
## Render, then look
## Budget and provenance
## On the page
direct-interface/references/threejs-best-practices.md
## R3F on WebGPU
## Scene and render-loop discipline
## Disposal — the leak discipline
## react-three-fiber (R3F)
## Anti-patterns
direct-interface/references/tier-budgets.md
## A tier is named for the job, not the package that currently does it
## Reading the budget
inspect-stack/references/ecosystems.md
# Authority conflicts outside PHP and JS
## Go — the shell binary is not the compiler
## Rust — a file in the directory overrides the toolchain manager
## .NET — `dotnet --version` reports a resolution, not a choice
## Python — the lock carries its own floor, and a stale file outranks nothing
## JVM — the version is not in the build script
## Cross-ecosystem overrides
## pnpm `catalog:` is an alias, not a version
## Red flags to add to the SKILL's list
inspect-stack/references/installed-versions.md
## Reading the JS lockfile without drowning
## PHP specifics worth extracting
## Monorepos and workspaces
## When to rescan
## The report
## Red flags to raise
## Anti-patterns
inspect-stack/references/package-hygiene.md
## Version-constraint strategy
## Lockfile discipline
## Upgrade strategy
## Anti-patterns, by name
## Verify version-sensitive flags before quoting them
integrate-components/references/aceternity-best-practices.md
## Install discipline
## The motion dependency is an architectural decision
## Performance budget per effect
## Reduced motion is non-negotiable
## SSR and hydration
## Anti-patterns
integrate-components/references/astryx-best-practices.md
## Installation and imports
## Component and template selection
## Review checklist
## Anti-patterns
integrate-components/references/component-libraries.md
## 2. Owned code versus a dependency
## 5. Composition over configuration
integrate-components/references/mui-best-practices.md
## Installation and imports
## Styling and customisation
## Review checklist
integrate-components/references/primereact-best-practices.md
## 3. Packages and imports
## 4. Theming
## 6. Renames
## 7. Folded, hooks, paid, missing
integrate-components/references/reui-best-practices.md
## What ReUI is and when to reach for it
## Install through the registry, not by hand-copying
## Shared foundations must stay aligned
## Don't run two primitive sets
## Performance and accessibility gates
## Anti-patterns
integrate-components/skills/mui-best-practices/references/mui.md
# Material UI structure digest — packages, imports, theme API, majors
## Package family
## Import shape
## Theme API (v6+)
## What each major removed or changed
## MUI X per major
## Joy UI
## Detection
integrate-components/skills/primereact-best-practices/references/v11-migration-map.md
# PrimeReact v10 → v11: prop-level migration map
## DataTable
## Select (was Dropdown / MultiSelect)
## Menus
## Other folds
## Removed components, and what to compose instead
## Provider (`PrimeReactProvider` from `@primereact/core`)
## Pass-through, types, hooks
## The v10-shape wrapper (the documented migration aid)
plan-cards/references/cards.md
# Specification and card handoff
plan-cards/skills/task-cards/references/agent-tags.md
# Card roles
## Closed vocabulary
## Derivation rule
## Tie-breakers
plan-change/references/domain-modeling.md
## Bounded contexts
## Where to start
## Tactical building blocks
## Aggregate design rules
## Context mapping
## Anti-patterns
plan-change/references/low-cognitive-load.md
## The goal: minimize what a reader has to hold in their head
## Function fits on screen
## Guard clauses over nesting
## Avoid boolean params
## Few live variables per scope
## When to apply
plan-change/references/solid-principles.md
## The lens, not the law
## S — Single Responsibility: one reason to change
## L — Liskov Substitution: subtypes honor the base contract
## I — Interface Segregation: no forced dependence on unused methods
## D — Dependency Inversion: abstractions at module boundaries
## When to apply
plan-change/references/system-design.md
## The rule: boundaries follow data ownership, not org charts
## Questions that decide a split
## Data ownership
## Scaling path
## Caching layers
## Single points of failure
## Present options, record rejections
## Anti-patterns
plan-change/references/yagni-check.md
## The core question
## The "delete until it hurts" test
## Pushing back on requirements bloat
## Before / after
## What YAGNI does not mean
## Quick review checklist
## When to apply
review-boundaries/references/api-auth.md
## Pick the token model
## Laravel: Sanctum vs Passport
## OAuth2 / OIDC — use the right flow
## Scopes and least privilege
## Refresh-token rotation
## Storage and transport
## Decide fast
## Reviewing an auth integration
## Anti-patterns
review-boundaries/references/data-privacy.md
## Know your data (the map)
## Data-subject rights — build the mechanisms => ## Data-subject rights — what the system must be able to do
## Consent and lawful basis
## Retention and deletion
## Audit trail
## Designing a feature that touches personal data
## Reviewing for privacy
## Anti-patterns
review-boundaries/references/security-review.md
## Severity is exploitability times impact
## Injection
## XSS
## Mass assignment
## File uploads
## CSRF
## Secrets
## Sessions and transport
## Errors and logs
## Anti-patterns
review-boundaries/references/threat-modeling.md
## 1. Model the system — assets and trust boundaries
## 2. Enumerate threats — STRIDE
## 3. Write abuse cases
## 4. Decide a response per threat => ## 4. Propose a response per threat
## A worked pass — password reset
## Prioritize by risk
## How much is enough
## Anti-patterns
review-diff/references/code-smells.md
## Detection discipline
## Bloaters — things that grew past comprehension
## Couplers — things that know too much about each other
## Change-preventers — things that make edits expensive
## Review protocol
review-diff/references/reuse-hygiene.md
## Before you reuse a symbol
## The deep pass, when a read cannot settle it
## Prefer the documented replacement
## Composition seams
review-failure-modes/references/concurrency-safety.md
## Core rule
## Check-then-act races
## Optimistic vs pessimistic
## Idempotency
## Queue and consumer safety
## Distributed locks
## Async pitfalls
## Transactions
## Worked micro-example: webhook-driven payment credit
## Boundaries
## Anti-patterns
review-failure-modes/references/error-handling-design.md
## Core rule
## Fail fast vs recover
## Catch placement
## No swallowing
## Fallbacks and quiet defaults
## Wrap and rethrow across boundaries
## Typed errors
## Report once
## Error messages
## User-facing vs internal
## Worked micro-example: order placement handler
## Anti-patterns
review-failure-modes/references/event-driven.md
## Choosing the transport
## Delivery semantics — name yours
## Consumer idempotency — the load-bearing pattern
## The outbox pattern — atomic "change state AND publish"
## Topic and partition design
## Sagas — multi-step workflows without a distributed transaction
## Dead-letter queues and poison messages
## Anti-patterns
review-failure-modes/references/observability-design.md
## Core rule
## Structured logging
## Log hygiene
## Metrics
## Tracing
## Alerting
## Health checks
## Worked micro-example: checkout request
## Anti-patterns
review-failure-modes/references/performance-tuning.md
## The loop
## First, reach for the right measurement
## Backend hotspots
## Cache correctness
## Load testing
## Anti-patterns
review-failure-modes/references/resilience-design.md
## Core rule
## Timeouts
## Retries
## Circuit breaking / fail fast
## Graceful degradation
## Backpressure and queues
## Blast-radius containment
## Worked micro-example: payment webhook handler
## Anti-patterns
review-sql/references/mariadb-best-practices.md
## MariaDB is not MySQL
## Version floors that matter
## InnoDB fundamentals still apply
## Strictness and modes
## System-versioned tables in practice
## Time, charset, replication
## Review checklist
review-sql/references/sql-best-practices.md
## Sargable predicates
## Join correctness
## NULL: three-valued logic
## Aggregation and windows
## Transactions
## Constraints declare truth
## Pagination
## Migrations
## Connection pooling
## Parameterization
## Before optimizing
review-sql/skills/mariadb-best-practices/references/galera.md
# Galera clustering — the failure vocabulary
## Certification failure ≠ deadlock, but wears its error code
## Flow control — the whole cluster runs at the slowest node's pace
## Joining and recovery — SST vs IST
## Quorum and split-brain
## DDL — two modes, pick per migration => ## DDL — two modes, the user picks per migration
## When NOT to apply this file
track-milestones/references/roadmap.md
# Roadmap format
verify-behavior/references/tdd.md
## Red is the point
## Green buys nothing extra
## Refactor includes the tests
## The test list
## Cycle size
## When TDD is the wrong tool
## Anti-patterns
verify-behavior/references/testing-best-practices.md
## PHP: Pest / PHPUnit
## JS/TS: Vitest / Jest
## Mocking discipline
## Assert behavior, never source text
## Anti-patterns
"""


if __name__ == "__main__":
    unittest.main()
