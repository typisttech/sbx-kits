# /// script
# requires-python = ">=3.11"
# dependencies = ["pyyaml"]
# ///
"""Run with uv run tests/test_codex_config.py."""

import os
from pathlib import Path
import subprocess
import tempfile
import tomllib
import unittest

import yaml


class TrustProjectsTest(unittest.TestCase):
    def setUp(self):
        kit = Path(__file__).resolve().parents[1] / "codex-config/codex-config.yaml"
        hooks = yaml.safe_load(kit.read_text())["capabilities"][0]["config"]["install"]
        self.command = next(h["command"] for h in hooks if h["description"] == "Trust projects")
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.home = Path(tmp.name).resolve()
        self.workspace = self.home / "my workspace"
        self.workspace.mkdir()
        self.config = self.home / "config.toml"
        self.config.touch()

    def trust(self, *paths):
        subprocess.run(
            ["sh", "-c", self.command],
            env={
                "PATH": os.environ["PATH"],
                "CODEX_HOME": str(self.home),
                "WORKSPACE_DIR": str(self.workspace),
                "CODEX_CONFIG_TRUSTED_PROJECTS": "\n".join(paths),
            },
            check=True,
            capture_output=True,
        )
        return tomllib.loads(self.config.read_text())["projects"]

    def test_rejects_paths_and_non_directories(self):
        (self.workspace / "link").symlink_to(self.home, target_is_directory=True)
        (self.workspace / "file").touch()
        for name in (".", "..", "./repo", "repo/", "nested/repo", "../outside",
                     str(self.workspace / "repo"), "link", "file"):
            with self.subTest(name=name):
                with self.assertRaises(subprocess.CalledProcessError) as error:
                    self.trust("valid", name)
                self.assertIn(b"subdirectory", error.exception.stderr)
                self.assertEqual(self.config.read_text(), "")

    def test_unique_child_names(self):
        (self.workspace / "my repo").mkdir()
        projects = self.trust("my repo", "", " my repo ", 'new "repo"')
        self.assertEqual(projects, {
            str(self.workspace / "my repo"): {"trust_level": "trusted"},
            str(self.workspace / 'new "repo"'): {"trust_level": "trusted"},
        })


if __name__ == "__main__":
    unittest.main()
