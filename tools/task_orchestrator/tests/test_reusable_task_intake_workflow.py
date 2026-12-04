import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[3]


class ReusableTaskIntakeWorkflowTests(unittest.TestCase):
    def test_reusable_workflow_checks_out_only_the_pinned_trusted_control_plane(self):
        workflow = (ROOT / ".github/workflows/agent-task-intake-reusable.yml").read_text(encoding="utf-8")
        self.assertIn("workflow_call:", workflow)
        self.assertIn("actions/checkout@v4", workflow)
        self.assertIn("repository: majidbusy09-blip/project-control-plane", workflow)
        self.assertIn("ref: 182dba57b9d65c92decd81d86c458edd68a672d9", workflow)
        self.assertNotIn("repository: majidbusy09-blip/jetconfig-vpn", workflow)
        self.assertNotIn("github.workflow_sha", workflow)
        self.assertNotIn("ref: main", workflow)
        self.assertIn("path: .jet-ai/central", workflow)
        self.assertIn("PYTHONPATH: src", workflow)
        self.assertIn("python -m jet_ai_control_plane.github_issue_intake", workflow)
        self.assertIn('os.environ["GITHUB_EVENT_PATH"]', workflow)
        self.assertIn('EVENT_FILE: ${{ runner.temp }}/event.json', workflow)
        self.assertIn("contents: read", workflow)
        self.assertIn("issues: read", workflow)
        self.assertNotIn("contents: write", workflow)
        self.assertNotIn("issues: write", workflow)

    def test_lease_pr_guard_and_revalidation_share_the_pinned_central_registry(self):
        workflows = (
            ".github/workflows/agent-lease-commands.yml",
            ".github/workflows/agent-pr-guard.yml",
            ".github/workflows/agent-task-pr-revalidation.yml",
            ".github/workflows/project-memory-audit.yml",
            ".github/workflows/central-task-inbox.yml",
        )
        for relative in workflows:
            with self.subTest(workflow=relative):
                workflow = (ROOT / relative).read_text(encoding="utf-8")
                self.assertIn("repository: majidbusy09-blip/project-control-plane", workflow)
                self.assertIn("ref: 182dba57b9d65c92decd81d86c458edd68a672d9", workflow)
                self.assertIn("path: .jet-ai/central", workflow)
                self.assertIn("token: ${{ secrets.JET_AI_CONTROL_PLANE_WRITE_TOKEN }}", workflow)
                self.assertIn("persist-credentials: false", workflow)
                self.assertIn(
                    "JET_AI_CENTRAL_PROJECT_ROOT: ${{ github.workspace }}/.jet-ai/central",
                    workflow,
                )

    def test_pinned_central_checkout_is_excluded_from_task_worktree_status(self):
        gitignore = (ROOT / ".gitignore").read_text(encoding="utf-8")
        self.assertIn(".jet-ai/central/", gitignore)

    def test_first_party_intake_workflow_uses_single_admission_event_without_opened_duplicates(self):
        workflow = (ROOT / ".github/workflows/agent-task-intake.yml").read_text(encoding="utf-8")
        self.assertIn("issues:", workflow)
        self.assertIn("types: [labeled, edited]", workflow)
        self.assertNotIn("types: [opened, labeled, edited]", workflow)
        self.assertIn("uses: ./.github/workflows/agent-task-intake-reusable.yml", workflow)
        self.assertIn("contents: read", workflow)
        self.assertIn("issues: read", workflow)


if __name__ == "__main__":
    unittest.main()
