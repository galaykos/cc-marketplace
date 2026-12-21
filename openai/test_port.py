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

from build import build, MARKETPLACE, SCHEMA
from catalog import CHECKS, HOST_ONLY, LISTINGS


def run(*args, cwd, env=None, data=None, expected=0):
    result = subprocess.run(args, cwd=cwd, env=env, input=data, text=True,
                            capture_output=True, timeout=30)
    if result.returncode != expected:
        raise AssertionError(f"{args} returned {result.returncode}, expected {expected}\n"
                             f"{result.stdout[:600]}\n{result.stderr[:600]}")
    return result.stdout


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

    def skill(self, name):
        return self.market / "plugins" / name / "skills" / LISTINGS[name][0]

    def script(self, name, script, *args, **kwargs):
        test = self.skill(name) / "scripts" / script
        return run({".py": "python3", ".mjs": "node"}.get(test.suffix, "bash"), test, *args,
                   cwd=self.project, env=self.env, **kwargs)

    def test_review_covers_catalog(self):
        readme = Path(__file__).with_name("README.md").read_text()
        rows = re.findall(r"\]\(\.\./plugins/([\w-]+)/README\.md\)", readme)
        self.assertCountEqual(rows, [*LISTINGS, *HOST_ONLY])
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
        self.assertEqual(preview.strip(), "User selection: " + ", ".join(LISTINGS))

    def test_packages(self):
        index = json.loads((self.market / ".agents/plugins/marketplace.json").read_text())
        self.assertEqual(index["name"], MARKETPLACE)
        self.assertEqual([row["name"] for row in index["plugins"]], list(LISTINGS))
        for row in index["plugins"]:
            name = row["name"]
            action = LISTINGS[name][0]
            plugin = self.market / row["source"]["path"]
            doc = self.skill(name) / "SKILL.md"
            with self.subTest(name=name):
                self.assertEqual(plugin, self.skill(name).parents[1])
                manifest = json.loads((plugin / "plugin.json").read_text())
                self.assertEqual(manifest["name"], name)
                self.assertEqual(manifest["$schema"], SCHEMA)
                ui = manifest["extensions"]["com.openai"]["interface"]
                for key in ["shortDescription", "displayName"]:
                    self.assertTrue(0 < len(ui[key]) <= 30)
                self.assertTrue(doc.read_text().startswith(f"---\nname: {action}\ndescription: "))
                self.assertEqual(list(plugin.rglob("SKILL.md")), [doc])
                with ZipFile(self.market / f"chatgpt/{name}.zip") as archive:
                    self.assertIsNone(archive.testzip())
                    local = manifest["extensions"]["com.openai"]
                    if name in CHECKS or name == "brain":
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
                    for ref in re.findall(r"\]\(([^)]+\.md)\)|\$S/(scripts/[\w.-]+\.\w+)", doc.read_text()):
                        self.assertIn(f"skills/{action}/" + (ref[0] or ref[1]), archive.namelist())
                for script in plugin.rglob("*.sh"):
                    run("bash", "-n", script, cwd=self.project)
                for script in plugin.rglob("*.py"):
                    compile(script.read_bytes(), str(script), "exec")

    @unittest.skipUnless(shutil.which("codex"), "optional local Codex CLI")
    def test_isolated_install(self):
        def codex(*args):
            return json.loads(run("codex", "plugin", *args, "--json", cwd=self.project, env=self.env))
        codex("marketplace", "add", self.market)
        for name in LISTINGS:
            result = codex("add", f"{name}@{MARKETPLACE}")
            installed = Path(result["installedPath"])
            self.assertTrue((installed / f"skills/{LISTINGS[name][0]}/SKILL.md").is_file())
            self.assertEqual((installed / "hooks/hooks.json").is_file(), name in CHECKS or name == "brain")
        state = codex("list", "--marketplace", MARKETPLACE)
        self.assertEqual({p["name"] for p in state["installed"] if p["enabled"]}, set(LISTINGS))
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
                    self.assertEqual({s["name"] for s in found}, {f"{n}:{v[0]}" for n, v in LISTINGS.items()})
                else:
                    self.assertEqual(len(found), 1 + sum(map(len, CHECKS.values())))
                    self.assertTrue(all(h["trustStatus"] == "untrusted" for h in found))
        finally:
            server.terminate()
            server.stdin.close()
            server.stdout.close()
            server.wait(timeout=10)

    def hook(self, name, command="", tool="Bash", event="PreToolUse"):
        plugin = self.market / "plugins" / name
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
        self.installer(self.market, "code-review", "testing")
        self.installer(self.market, "code-review")
        self.installer(self.market, "--scope", "user", "--update")
        report = run("codex", "plugin", "list", "--json", "--marketplace", MARKETPLACE,
                     cwd=self.project, env=self.env)
        self.assertEqual({p["name"] for p in json.loads(report)["installed"]}, {"code-review", "testing"})

    @unittest.skipUnless(sys.version_info >= (3, 11), "local config requires tomllib")
    def test_project_config(self):
        from unittest.mock import patch
        run("git", "init", "-q", cwd=self.project, env=self.env)
        config = self.project / ".codex/config.toml"
        config.parent.mkdir()
        original = '# keep\n[plugins."testing@cc-openai"]\nenabled = false\n'
        config.write_text(original)
        args = ("--project", self.project, "testing", "code-review")
        with (patch("install.refresh_local", return_value=([], [])) as refresh,
              patch("shutil.which", return_value="codex")):
            self.installer(self.market, *args, "--dry-run")
            self.assertEqual(config.read_text(), original)
            self.assertIn(".codex/", run("git", "status", "--short", cwd=self.project, env=self.env))
            refresh.assert_not_called()
            self.installer(self.market, *args)
            refresh.assert_called_once_with(self.project.resolve(), ["code-review"], self.market)
            saved = config.read_text()
            self.assertTrue(saved.startswith(original))
            self.assertEqual(saved.count("testing@cc-openai"), 1)
            self.installer(self.market, "--update", "--project", self.project)
            refresh.assert_called_with(self.project.resolve(), ["code-review"], self.market)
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
        local("testing")
        self.assertEqual(set(installed(one)), {"testing"})
        manifest = market / "plugins/testing/plugin.json"
        data = json.loads(manifest.read_text())
        data["version"] = "9.9.9"
        manifest.write_text(json.dumps(data))
        skill = market / "plugins/testing/skills" / LISTINGS["testing"][0] / "SKILL.md"
        skill.write_text(skill.read_text() + "\nUpdated fixture.\n")
        local("--update")
        self.assertEqual(installed(one), {"testing": "9.9.9"})
        local("--all")
        saved = config.read_text()
        local("--all")
        self.assertEqual(config.read_text(), saved)
        self.assertFalse(run("git", "status", "--short", cwd=one, env=self.env))
        self.assertEqual(set(installed(one)), set(LISTINGS))
        self.check_discovery(one)
        self.assertEqual(installed(two), {})
        self.check_discovery(two, empty=True)
        self.installer(market, "--scope", "user", "--update")
        self.assertEqual(profile.read_text(), trust)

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
        self.assertEqual(config.read_text().count("@cc-openai"), len(LISTINGS) - 1)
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
        keep = ('[plugins."candor@cc-openai"]\nenabled = true\n'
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
            ("command-guard", "php artisan migrate:fresh"),
            ("git-workflow", "git commit -m 'Co-Authored-By: Codex <bot@example.org>'"),
            ("ui-libraries", "npx astryx init"),
            ("ui-libraries", "./bin/npx astryx init"),
            ("ui-libraries", "env /usr/bin/npm exec astryx init"),
            ("command-guard", "./bin/terraform apply -auto-approve"),
            ("command-guard", "/usr/bin/terraform destroy"),
            ("stack-scan", "npx skills add o/r --global"),
            ("stack-scan", "npm audit fix --force"),
        ]:
            with self.subTest(name=name, command=command):
                self.assertEqual(self.hook(name, command)[0]["permissionDecision"], "deny")
                self.assertFalse(self.hook(name, "git status"))
        self.assertIn("DENY", self.script("command-guard", "destructive-guard.sh",
                                          "--check", "php artisan migrate:fresh", expected=2))

        self.assertIn("ASK", self.script("command-guard", "destructive-guard.sh",
                                         "--check", "./bin/terraform apply -auto-approve", expected=1))
        self.assertFalse(self.hook("command-guard", "echo ./bin/terraform apply -auto-approve"))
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
        # build.py drops a whole section that names a Claude path, so a guide can lose its rules without a word.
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


if __name__ == "__main__":
    unittest.main()
