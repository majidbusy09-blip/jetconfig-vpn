from __future__ import annotations

import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
LEASE_WORKFLOW = ROOT / ".github/workflows/agent-lease-commands.yml"
ORCHESTRATOR_WORKFLOW = ROOT / ".github/workflows/task-orchestrator.yml"
INTAKE_WORKFLOW = ROOT / ".github/workflows/agent-task-intake-reusable.yml"
CENTRAL_SESSION_SHA = "7c8a5565b85c801c29065e8109019a5578b5c48e"
PRIVATE_RUNNER_SHA = CENTRAL_SESSION_SHA
PUBLIC_GATEWAY = "./.github/workflows/session-delivery-gateway.yml"
GATEWAY_WORKFLOW = ROOT / ".github/workflows/session-delivery-gateway.yml"


class CentralSessionDeliveryCallTests(unittest.TestCase):
    def test_lease_workflow_delegates_session_delivery_to_public_gateway(self):
        workflow = LEASE_WORKFLOW.read_text(encoding="utf-8")
        self.assertIn("issue_comment:", workflow)
        self.assertIn("outputs:", workflow)
        self.assertIn("session_artifact_name:", workflow)
        self.assertIn("artifact_name=", workflow)
        self.assertIn("Upload canonical session-delivery input", workflow)
        self.assertIn("uses: " + PUBLIC_GATEWAY, workflow)
        self.assertIn("central_ref: " + CENTRAL_SESSION_SHA, workflow)
        self.assertIn("session_artifact_name: ${{ needs['lease-command'].outputs.session_artifact_name }}", workflow)
        self.assertIn("JET_AI_CONTROL_PLANE_WRITE_TOKEN: ${{ secrets.JET_AI_CONTROL_PLANE_WRITE_TOKEN }}", workflow)
        self.assertIn("persist-credentials: false", workflow)
        self.assertNotIn("path: central-state", workflow)
        self.assertNotIn("python -m tools.task_orchestrator.session_delivery", workflow)
        self.assertIn('json.dumps(payload, ensure_ascii=False, sort_keys=True) + "\\n"', workflow)
        self.assertIn('output.write("artifact_name=" + os.environ["ARTIFACT_NAME"] + "\\n")', workflow)

    def test_task_intake_uses_public_gateway_and_pinned_private_runner(self):
        workflow = INTAKE_WORKFLOW.read_text(encoding="utf-8")
        self.assertIn("workflow_call:", workflow)
        self.assertIn("CENTRAL_REF: " + PRIVATE_RUNNER_SHA, workflow)
        self.assertIn("repository: majidbusy09-blip/project-control-plane", workflow)
        self.assertIn("python -m jet_ai_control_plane.task_intake_runner", workflow)
        self.assertIn("path: central-code", workflow)
        self.assertIn("path: central-state", workflow)
        self.assertIn("GITHUB_EVENT_PATH", workflow)
        self.assertIn("persist-credentials: false", workflow)
        self.assertNotIn("project-control-plane/.github/workflows/task-intake-reusable.yml@", workflow)
        self.assertNotIn("git merge", workflow)
        self.assertNotIn("git rebase", workflow)


    def test_public_gateway_runs_private_central_session_delivery_contract(self):
        workflow = GATEWAY_WORKFLOW.read_text(encoding="utf-8")
        self.assertIn("workflow_call:", workflow)
        self.assertIn("central_ref:", workflow)
        self.assertIn("session_artifact_name:", workflow)
        self.assertIn("JET_AI_CONTROL_PLANE_WRITE_TOKEN:", workflow)
        self.assertIn("repository: majidbusy09-blip/project-control-plane", workflow)
        self.assertIn("ref: ${{ inputs.central_ref }}", workflow)
        self.assertIn("validate_session_delivery_gate", workflow)
        self.assertIn("path: central-state", workflow)
        self.assertIn("path: project", workflow)
        self.assertIn("python -m \"$ADAPTER_MODULE\"", workflow)
        self.assertIn("Diagnose caller project checkout cleanliness", workflow)
        self.assertIn('git -C "$PROJECT_PATH" status --porcelain --untracked-files=all', workflow)
        self.assertIn('PYTHONDONTWRITEBYTECODE: "1"', workflow)
        self.assertIn("Verify session preparation left the project checkout clean", workflow)

    def test_ci_uses_the_same_immutable_central_code_pin(self):
        workflow = ORCHESTRATOR_WORKFLOW.read_text(encoding="utf-8")
        self.assertIn("ref: " + CENTRAL_SESSION_SHA, workflow)
        self.assertNotIn("ref: c3458f08caf90e832cee0b92fb08c9d176111fbe", workflow)


if __name__ == "__main__":
    unittest.main()
