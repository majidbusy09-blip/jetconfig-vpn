import unittest
from unittest.mock import patch

from tools.task_orchestrator.github_task_issue_revalidator import (
    RevalidationError, revalidate_issue_event,
)

REPOSITORY = "majidbusy09-blip/jetconfig-vpn"
REPOSITORY_METADATA = {"id": 1349356614, "full_name": REPOSITORY, "html_url": "https://github.com/" + REPOSITORY, "default_branch": "main"}


def task_body():
    import json
    task = {
        "schema_version": 1, "task_id": "task-42",
        "goal": "Bounded docs update.", "capability": "documentation",
        "risk": "low", "assigned_agent": "any",
        "allow": ["docs/**"], "exclude": ["docs/private/**"],
        "scope_reason": "Docs only.",
        "verification_profiles": ["python-tooling-tests"],
    }
    fence = chr(96) * 3
    return "<!-- jet-agent-task:v1 -->\n" + fence + "json\n" + json.dumps(task) + "\n" + fence


def issue_event(action="edited"):
    return {
        "action": action,
        "repository": dict(REPOSITORY_METADATA),
        "issue": {
            "number": 42, "state": "open", "body": task_body(),
            "labels": [{"name": "agent-task"}],
        },
    }


class TaskIssueRevalidatorTests(unittest.TestCase):
    def test_non_task_issue_is_skipped_without_api_scan(self):
        event = issue_event()
        event["issue"]["labels"] = []
        with patch("tools.task_orchestrator.github_task_issue_revalidator.api_get") as api:
            result = revalidate_issue_event(event, token="read-token", repository=REPOSITORY)
        self.assertEqual(result["status"], "not-agent-task")
        api.assert_not_called()

    def test_unlabeling_agent_task_still_revalidates_linked_prs(self):
        event = issue_event("unlabeled")
        event["issue"]["labels"] = []
        event["label"] = {"name": "agent-task"}
        with patch(
            "tools.task_orchestrator.github_task_issue_revalidator.api_get",
            side_effect=[REPOSITORY_METADATA, []],
        ) as api:
            result = revalidate_issue_event(event, token="read-token", repository=REPOSITORY)
        self.assertEqual(result["status"], "revalidated")
        self.assertEqual(result["checked_prs"], 0)
        self.assertEqual(api.call_count, 2)

    def test_issue_event_revalidates_only_prs_linked_by_envelope(self):
        from tools.task_orchestrator.github_task_pr_guard import MARKER
        import json
        fence = chr(96) * 3
        body = MARKER + "\n" + fence + "json\n" + json.dumps({
            "schema_version": 1, "task_issue": 42,
            "owner": "chatgpt", "claim_id": "a" * 16,
        }) + "\n" + fence
        pr = {
            "number": 9, "state": "open", "body": body,
            "base": {"ref": "main", "sha": "b" * 40,
                     "repo": {"full_name": REPOSITORY}},
            "head": {"sha": "c" * 40, "ref": "agent/task-42",
                     "repo": {"full_name": REPOSITORY}},
        }
        with patch(
            "tools.task_orchestrator.github_task_issue_revalidator.api_get",
            side_effect=[REPOSITORY_METADATA, [pr]],
        ), patch(
            "tools.task_orchestrator.github_task_issue_revalidator.validate_agent_pr",
            return_value={"status": "validated-agent-pr", "pr_number": 9},
        ) as validate:
            result = revalidate_issue_event(issue_event(), token="read-token",
                                            repository=REPOSITORY)
        self.assertEqual(result["checked_prs"], 1)
        validate.assert_called_once()

    def test_rejects_invalid_event_and_invalid_task_body(self):
        with self.assertRaises(RevalidationError):
            revalidate_issue_event(issue_event("deleted"), token="x", repository=REPOSITORY)
        event = issue_event()
        event["issue"]["body"] = "invalid"
        with patch("tools.task_orchestrator.github_task_issue_revalidator.api_get") as api:
            with self.assertRaises(RevalidationError):
                revalidate_issue_event(event, token="x", repository=REPOSITORY)
        api.assert_not_called()


    def test_registered_v2_issue_can_be_revalidated_without_authorizing_a_pr(self):
        import copy
        import json
        from pathlib import Path
        from tools.task_orchestrator.project_registry import manifest_digest

        root = Path(__file__).resolve().parents[3]
        schema = json.loads((root / "docs/PROJECT_MANIFEST_SCHEMA.json").read_text(encoding="utf-8"))
        manifest = copy.deepcopy(schema["examples"][0])
        manifest["lifecycle"] = "registered"
        repository = manifest["repository"]
        binding = {
            "project_id": manifest["project_id"],
            "repository_id": repository["repository_id"],
            "repository_full_name": repository["full_name"],
            "default_branch": repository["default_branch"],
            "manifest_schema_version": manifest["schema_version"],
            "manifest_sha256": manifest_digest(manifest),
        }
        task = {
            "schema_version": 2, "task_id": "sample-task",
            "goal": "Read-only investigation of project task intake.",
            "capability": "investigation", "risk": "low", "assigned_agent": "chatgpt",
            "allow": ["docs/**"], "exclude": [],
            "scope_reason": "No implementation changes or execution.",
            "verification_profiles": ["python-tooling-tests"], "project_binding": binding,
        }
        fence = chr(96) * 3
        event = issue_event()
        event["issue"]["body"] = (
            "<!-- jet-agent-task:v2 -->\n" + fence + "json\n" +
            json.dumps(task) + "\n" + fence
        )
        with patch(
            "tools.task_orchestrator.github_task_issue_revalidator.load_pinned_project_configuration",
            return_value=(schema, [manifest]),
        ), patch(
            "tools.task_orchestrator.github_task_issue_revalidator.api_get",
            side_effect=[REPOSITORY_METADATA, []],
        ):
            result = revalidate_issue_event(event, token="read-token", repository=REPOSITORY)
        self.assertEqual(result["status"], "revalidated")
        self.assertEqual(result["checked_prs"], 0)

    def test_registered_v2_issue_cannot_revalidate_a_linked_pr_as_authorized(self):
        import copy
        import hashlib
        import json
        from pathlib import Path
        from tools.task_orchestrator.project_registry import manifest_digest
        from tools.task_orchestrator.github_task_pr_guard import GuardError

        root = Path(__file__).resolve().parents[3]
        schema = json.loads((root / "docs/PROJECT_MANIFEST_SCHEMA.json").read_text(encoding="utf-8"))
        manifest = copy.deepcopy(schema["examples"][0])
        manifest["lifecycle"] = "registered"
        repository = manifest["repository"]
        binding = {
            "project_id": manifest["project_id"],
            "repository_id": repository["repository_id"],
            "repository_full_name": repository["full_name"],
            "default_branch": repository["default_branch"],
            "manifest_schema_version": manifest["schema_version"],
            "manifest_sha256": manifest_digest(manifest),
        }
        task = {
            "schema_version": 2, "task_id": "sample-task",
            "goal": "Read-only investigation of project task intake.",
            "capability": "investigation", "risk": "low", "assigned_agent": "chatgpt",
            "allow": ["docs/**"], "exclude": [],
            "scope_reason": "No implementation changes or execution.",
            "verification_profiles": ["python-tooling-tests"], "project_binding": binding,
        }
        fence = chr(96) * 3
        body = "<!-- jet-agent-task:v2 -->\n" + fence + "json\n" + json.dumps(task) + "\n" + fence
        event = issue_event()
        event["issue"]["body"] = body
        pr_envelope = {
            "schema_version": 2, "task_issue": 42, "owner": "chatgpt",
            "claim_id": "a" * 16, "issue_body_sha256": hashlib.sha256(body.encode()).hexdigest(),
            "project_binding": binding, "base_sha": "b" * 40,
        }
        pr_body = "<!-- jet-agent-pr:v2 -->\n" + fence + "json\n" + json.dumps(pr_envelope) + "\n" + fence
        pr = {"number": 7, "state": "open", "body": pr_body}
        with patch(
            "tools.task_orchestrator.github_task_issue_revalidator.load_pinned_project_configuration",
            return_value=(schema, [manifest]),
        ), patch(
            "tools.task_orchestrator.github_task_issue_revalidator.api_get",
            side_effect=[REPOSITORY_METADATA, [pr]],
        ), patch(
            "tools.task_orchestrator.github_task_issue_revalidator.validate_agent_pr",
            side_effect=GuardError("Linked project is not active."),
        ):
            with self.assertRaisesRegex(RevalidationError, "no longer valid"):
                revalidate_issue_event(event, token="read-token", repository=REPOSITORY)


if __name__ == "__main__":
    unittest.main()
