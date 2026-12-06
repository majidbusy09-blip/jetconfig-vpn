import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[3]
CENTRAL_INTAKE_SHA = "81ba7d6eb7f0769b43bdc7f4c2317f964fc19cda"
CENTRAL_SESSION_SHA = "6a53af4f843ca1fdfc571f39b10f0f0b22ace4bc"


class ReusableTaskIntakeWorkflowTests(unittest.TestCase):
    def test_public_gateway_checks_out_pinned_private_code_and_runs_private_intake(self):
        workflow = (ROOT / ".github/workflows/agent-task-intake-reusable.yml").read_text(encoding="utf-8")
        self.assertIn("workflow_call:", workflow)
        self.assertIn("repository: majidbusy09-blip/project-control-plane", workflow)
        self.assertIn("ref: " + CENTRAL_INTAKE_SHA, workflow)
        self.assertIn("path: central-code", workflow)
        self.assertIn("path: central-state", workflow)
        self.assertIn("python -m jet_ai_control_plane.task_intake_runner", workflow)
        self.assertIn("GITHUB_EVENT_PATH", workflow)
        self.assertNotIn("github.event_path", workflow)
        self.assertIn("CALLER_REPOSITORY_ID", workflow)
        self.assertIn("JET_AI_CONTROL_PLANE_WRITE_TOKEN:", workflow)
        self.assertIn("persist-credentials: false", workflow)
        self.assertNotIn("uses: majidbusy09-blip/project-control-plane/.github/workflows/task-intake-reusable.yml@", workflow)
        self.assertNotIn("git merge", workflow)
        self.assertNotIn("git rebase", workflow)
        self.assertIn("contents: read", workflow)
        self.assertIn("issues: read", workflow)
        self.assertNotIn("contents: write", workflow)
        self.assertNotIn("issues: write", workflow)

    def test_legacy_repository_dispatch_receiver_is_retired(self):
        self.assertFalse((ROOT / ".github/workflows/central-task-inbox.yml").exists())

    def test_issue_entry_point_passes_only_the_required_central_secret(self):
        workflow = (ROOT / ".github/workflows/agent-task-intake.yml").read_text(encoding="utf-8")
        self.assertIn("uses: ./.github/workflows/agent-task-intake-reusable.yml", workflow)
        self.assertIn(
            "JET_AI_CONTROL_PLANE_WRITE_TOKEN: ${{ secrets.JET_AI_CONTROL_PLANE_WRITE_TOKEN }}",
            workflow,
        )
        self.assertNotIn("secrets: inherit", workflow)

    def test_lease_pr_guard_and_revalidation_use_immutable_central_pins(self):
        workflows = (
            ".github/workflows/agent-lease-commands.yml",
            ".github/workflows/agent-pr-guard.yml",
            ".github/workflows/agent-task-pr-revalidation.yml",
            ".github/workflows/project-memory-audit.yml",
        )
        for relative in workflows:
            with self.subTest(workflow=relative):
                workflow = (ROOT / relative).read_text(encoding="utf-8")
                self.assertIn("repository: majidbusy09-blip/project-control-plane", workflow)
                self.assertIn("token: ${{ secrets.JET_AI_CONTROL_PLANE_WRITE_TOKEN }}", workflow)
                if relative == ".github/workflows/agent-lease-commands.yml":
                    self.assertIn("ref: " + CENTRAL_SESSION_SHA, workflow)
                    self.assertIn("path: central-code", workflow)
                    self.assertIn("persist-credentials: false", workflow)
                    self.assertIn("uses: majidbusy09-blip/project-control-plane/.github/workflows/session-delivery-reusable.yml@" + CENTRAL_SESSION_SHA, workflow)
                    self.assertNotIn("path: central-state", workflow)
                    self.assertNotIn("python -m tools.task_orchestrator.session_delivery", workflow)
                    self.assertIn(
                        "JET_AI_CENTRAL_PROJECT_ROOT: ${{ github.workspace }}/central-code",
                        workflow,
                    )
                else:
                    self.assertIn("ref: 182dba57b9d65c92decd81d86c458edd68a672d9", workflow)
                    self.assertIn("path: .jet-ai/central", workflow)
                    self.assertIn("persist-credentials: false", workflow)


if __name__ == "__main__":
    unittest.main()
