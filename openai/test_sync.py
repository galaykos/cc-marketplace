#!/usr/bin/env python3
"""Local-only tests for change detection and candidate preparation."""
import json
import os
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

import sync


class SyncTests(unittest.TestCase):
    def setUp(self):
        scratch = tempfile.TemporaryDirectory()
        self.addCleanup(scratch.cleanup)
        self.root = Path(scratch.name)
        self.enterContext(patch.object(sync, "ROOT", self.root))
        self.enterContext(patch.dict(os.environ, HOME=scratch.name, GIT_ALLOW_PROTOCOL="file"))
        sync.git("init", "-q", "-b", "master")
        sync.git("config", "user.email", "test@example.invalid")
        sync.git("config", "user.name", "Test")
        self.rule = self.root / "plugins/ccm-guard/skills/rule.md"
        self.rule.parent.mkdir(parents=True)
        self.rule.write_text("original")
        sync.git("add", ".")
        sync.git("commit", "-qm", "Source")
        self.review = {}
        sync.record(self.review, sync.fingerprints(), "ccm-guard", "adapted", "initial review")

    def test_changed_and_removed_rules_need_fresh_review(self):
        sync.check_reviews(self.review, sync.fingerprints())
        for change in ("edit", "rename", "delete"):
            if change == "edit":
                self.rule.write_text("revised")
            elif change == "rename":
                self.rule = self.rule.rename(self.rule.with_name("renamed.md"))
            else:
                self.rule.unlink()
            sync.git("add", "-A")
            current = sync.fingerprints()
            with self.assertRaisesRegex(ValueError, "ccm-guard"):
                sync.check_reviews(self.review, current)
            sync.record(self.review, current, "ccm-guard", "claude-only", "Host-specific prompt")
            sync.check_reviews(self.review, current)

    def test_shared_and_new_inputs(self):
        (self.root / "templates").mkdir()
        (self.root / "templates/intro").write_text("text")
        (self.root / "plugins/new").mkdir()
        (self.root / "plugins/new/file").touch()
        sync.git("add", ".")
        current = sync.fingerprints()
        with self.assertRaisesRegex(ValueError, "@shared, new"):
            sync.check_reviews(self.review, current)
        with self.assertRaises(ValueError):
            sync.record(self.review, current, "new", "adapted", " ")
        with self.assertRaises(ValueError):
            sync.record(self.review, current, "typo", "shared", "bad group")

    def test_tests_are_inputs(self):
        case = self.root / "tests/ccm-guard/gate.test.sh"
        case.parent.mkdir(parents=True)
        for text in ("exit 0", "exit 1"):
            case.write_text(text)
            sync.git("add", ".")
            current = sync.fingerprints()
            with self.assertRaisesRegex(ValueError, "required for @shared. Review"):
                sync.check_reviews(self.review, current)
            sync.record(self.review, current, "@shared", "claude-only", "Tests a Claude hook")
            sync.check_reviews(self.review, current)

    def test_version_guard(self):
        path = "plugins/example/hooks/check"
        before = {"example": "1.2.10"}
        for new in ({}, {path: "changed"}, {path: "different mode"}):
            for version in ("1.2.10", "1.2.9"):
                with self.assertRaisesRegex(ValueError, "increase"):
                    sync.compare({path: "old"}, new, before, {"example": version})
            self.assertEqual(sync.compare({path: "old"}, new, before, {"example": "1.3.0"}), {path})
        self.assertEqual(sync.compare({}, {}, before, before), set())

    def test_release_has_own_history_and_does_not_modify_source(self):
        source = sync.git("rev-parse", "HEAD")
        release = sync.git("commit-tree", sync.git("hash-object", "-w", "-t", "tree", os.devnull),
                           "-m", "empty distribution")
        scratch = tempfile.TemporaryDirectory()
        self.addCleanup(scratch.cleanup)
        out = Path(scratch.name) / "market"
        manifest = out / "plugins/sample/plugin.json"
        manifest.parent.mkdir(parents=True)
        manifest.write_text(json.dumps({"version": "1.0.0"}))
        revision = sync.candidate(out, release, True)
        staged = sync.prepare_commit(revision, release)
        self.assertEqual(sync.git("rev-parse", staged["commit"] + "^"), release)
        self.assertEqual(sync.git("rev-parse", "HEAD"), source)
        self.assertEqual(sync.git("status", "--porcelain"), "")
        self.assertEqual(list(sync.tree(staged["commit"])), ["plugins/sample/plugin.json"])
        self.assertIn(source, sync.git("log", "-1", "--format=%B", staged["commit"]))
        self.assertIsNone(sync.candidate(out, staged["commit"], False))
        sync.git("update-ref", "refs/remotes/origin/" + staged["branch"], staged["commit"])
        self.assertEqual(sync.prepare_commit(revision, release), staged)
        hook = manifest.with_name("check.sh")
        hook.write_text("# check\n")
        with self.assertRaisesRegex(ValueError, "increase"):
            sync.candidate(out, staged["commit"], False)
        manifest.write_text(json.dumps({"version": "1.0.1"}))
        revised = sync.prepare_commit(sync.candidate(out, release, True), release)
        self.assertEqual(sync.git("rev-parse", revised["commit"] + "^"), staged["commit"])


if __name__ == "__main__":
    unittest.main()
