"""Local-only tests for the JET VPN central session-delivery adapter."""
from __future__ import annotations

import subprocess
import tempfile
import unittest
from pathlib import Path

from tools.task_orchestrator.session_delivery import (
    JetVpnSessionDeliveryError,
    derive_source_paths,
)


class SessionDeliverySourceSelectionTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.root = Path(self.temp.name)
        subprocess.run(["git", "init", "-q"], cwd=self.root, check=True)
        subprocess.run(["git", "config", "user.name", "JET VPN Test"], cwd=self.root, check=True)
        subprocess.run(["git", "config", "user.email", "jet-vpn-test@example.invalid"], cwd=self.root, check=True)
        files = {
            "AGENTS.md": "required project memory\n",
            "tools/task_orchestrator/worker.py": "safe source\n",
            "tools/secrets/token.txt": "must never be selected\n",
            "android/key.properties": "signing secret\n",
            "lib/main.dart": "application source\n",
            ".env.production": "secret\n",
        }
        for name, value in files.items():
            target = self.root / name
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_text(value, encoding="utf-8")
        subprocess.run(["git", "add", "-A"], cwd=self.root, check=True)
        subprocess.run(["git", "commit", "-qm", "fixture"], cwd=self.root, check=True)
        self.revision = subprocess.check_output(
            ["git", "rev-parse", "HEAD"], cwd=self.root, text=True
        ).strip()
        self.task = {"allow": ["**/*"], "exclude": []}
        self.manifest = {
            "memory": {"required_documents": ["AGENTS.md"]},
            "protected_paths": ["android/key.properties"],
        }

    def tearDown(self):
        self.temp.cleanup()

    def test_selects_only_allowed_non_secret_tracked_sources(self):
        selected = derive_source_paths(
            project_root=self.root, source_revision=self.revision,
            task=self.task, manifest=self.manifest,
        )
        self.assertIn("tools/task_orchestrator/worker.py", selected)
        self.assertIn("lib/main.dart", selected)
        self.assertNotIn("AGENTS.md", selected)
        self.assertNotIn("tools/secrets/token.txt", selected)
        self.assertNotIn("android/key.properties", selected)
        self.assertNotIn(".env.production", selected)

    def test_rejects_malformed_source_revision(self):
        with self.assertRaises(JetVpnSessionDeliveryError):
            derive_source_paths(
                project_root=self.root, source_revision="main",
                task=self.task, manifest=self.manifest,
            )

    def test_rejects_empty_allowlist(self):
        with self.assertRaises(JetVpnSessionDeliveryError):
            derive_source_paths(
                project_root=self.root, source_revision=self.revision,
                task={"allow": [], "exclude": []}, manifest=self.manifest,
            )


if __name__ == "__main__":
    unittest.main()
