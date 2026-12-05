"""Prepare and durably persist a JET VPN human task session.

This adapter is data-only. It validates the schema-3 handoff against the
trusted JET VPN manifest, prepares bounded context at the exact leased base,
and persists only the canonical inbox pointer plus immutable handoff/audit
records through the central fast-forward-only contract. It never invokes a
model, executes application code, applies patches, merges, releases, or deploys.
"""
from __future__ import annotations

import argparse
import fnmatch
import hashlib
import json
import os
import re
import subprocess
import sys
from datetime import datetime, timezone
from pathlib import Path
from typing import Any

PROJECT_ID = "jet-vpn"
REPOSITORY_ID = "1349356614"
REPOSITORY_FULL_NAME = "majidbusy09-blip/jetconfig-vpn"
SHA_RE = re.compile(r"^(?:[0-9a-f]{40}|[0-9a-f]{64})$")
PROTECTED_PARTS = {
    ".git", ".agent", ".secrets", "secrets", "credentials",
    "keystore", "signing", "release-assets",
}
PROTECTED_NAMES = {
    ".env", ".env.local", ".env.production", "key.properties",
    "credentials.json", "google-services.json", "upload-keystore.jks",
}
PROTECTED_SUFFIXES = {".pem", ".p12", ".pfx", ".jks", ".keystore", ".mobileprovision"}


class JetVpnSessionDeliveryError(ValueError):
    """The verified lease could not be safely converted into a durable session."""


def _git(root: Path, *args: str, check: bool = True) -> str:
    result = subprocess.run(
        ["git", *args], cwd=root, text=True, encoding="utf-8",
        stdout=subprocess.PIPE, stderr=subprocess.PIPE, check=False, shell=False,
    )
    if check and result.returncode:
        raise JetVpnSessionDeliveryError("Fixed Git operation failed: " + result.stderr.strip()[:800])
    return result.stdout.strip()


def _real_git_root(value: str | Path, label: str) -> Path:
    path = Path(value)
    if path.is_symlink() or not path.is_dir() or not (path / ".git").exists():
        raise JetVpnSessionDeliveryError(label + " must be a real Git working tree.")
    return path.resolve(strict=True)


def derive_source_paths(
    *, project_root: Path, source_revision: str, task: dict[str, Any],
    manifest: dict[str, Any], max_total_files: int = 100,
) -> list[str]:
    """Select tracked files deterministically from task allow/exclude patterns."""
    if not SHA_RE.fullmatch(source_revision or ""):
        raise JetVpnSessionDeliveryError("Source revision must be a full Git SHA.")
    allowed, excluded = task.get("allow"), task.get("exclude")
    memory = manifest.get("memory")
    required = memory.get("required_documents") if isinstance(memory, dict) else None
    protected = manifest.get("protected_paths", [])
    if not isinstance(allowed, list) or not allowed or not isinstance(excluded, list):
        raise JetVpnSessionDeliveryError("Task allow/exclude patterns are incomplete.")
    if not isinstance(required, list) or not isinstance(protected, list):
        raise JetVpnSessionDeliveryError("Trusted manifest memory/protected path policy is malformed.")
    result = subprocess.run(
        ["git", "ls-tree", "-r", "-z", "--name-only", source_revision],
        cwd=project_root, stdout=subprocess.PIPE, stderr=subprocess.PIPE, check=False, shell=False,
    )
    if result.returncode:
        raise JetVpnSessionDeliveryError("Could not enumerate tracked files at the pinned source revision.")
    try:
        paths = [item.decode("utf-8", errors="strict") for item in result.stdout.split(b"\\0") if item]
    except UnicodeDecodeError as exc:
        raise JetVpnSessionDeliveryError("Tracked source paths are not valid UTF-8.") from exc
    selected, required_set = [], set(required)
    for path in sorted(paths):
        parts, name = path.split("/"), path.split("/")[-1].lower()
        if path in required_set or any(part.lower() in PROTECTED_PARTS for part in parts):
            continue
        if name in PROTECTED_NAMES or name.startswith(".env") or Path(name).suffix in PROTECTED_SUFFIXES:
            continue
        if any(path == item or path.startswith(item.rstrip("/") + "/") for item in protected if isinstance(item, str)):
            continue
        if any(fnmatch.fnmatchcase(path, pattern) for pattern in excluded):
            continue
        if any(fnmatch.fnmatchcase(path, pattern) for pattern in allowed):
            selected.append(path)
    limit = max_total_files - len(required_set)
    if limit < 1 or not selected:
        raise JetVpnSessionDeliveryError("No eligible source files remain inside the task allowlist.")
    if len(selected) > limit:
        raise JetVpnSessionDeliveryError("Task allowlist selects too many source files; narrow it first.")
    return selected


def _read_inbox_session(state_root: Path, *, binding: dict[str, Any], issue_number: int, task_id: str):
    path = state_root / ".agent" / "inbox" / REPOSITORY_ID / (str(issue_number) + ".json")
    if path.is_symlink() or not path.is_file():
        raise JetVpnSessionDeliveryError("Canonical central inbox record is missing or unsafe.")
    try:
        record = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, UnicodeError, json.JSONDecodeError) as exc:
        raise JetVpnSessionDeliveryError("Canonical central inbox record is unreadable.") from exc
    if (
        not isinstance(record, dict)
        or record.get("repository_id") != REPOSITORY_ID
        or record.get("repository") != REPOSITORY_FULL_NAME
        or record.get("issue_number") != issue_number
        or record.get("task_id") != task_id
        or record.get("project_id") != PROJECT_ID
        or record.get("manifest_sha256") != binding.get("manifest_sha256")
    ):
        raise JetVpnSessionDeliveryError("Central inbox identity differs from the exact JET VPN task.")
    artifact = record.get("intake_artifact")
    if (
        not isinstance(artifact, dict) or artifact.get("implementation_eligible") is not True
        or artifact.get("project_binding") != binding
        or not isinstance(artifact.get("task"), dict)
        or artifact["task"].get("task_id") != task_id
    ):
        raise JetVpnSessionDeliveryError("Central inbox task is not implementation-eligible.")
    status, session = record.get("queue_status"), record.get("session")
    if status == "awaiting_claim":
        if session is not None:
            raise JetVpnSessionDeliveryError("Awaiting-claim inbox record unexpectedly contains a session.")
        return None, None
    if status == "in_progress" and isinstance(session, dict) and session.get("status") == "workspace_prepared":
        handoff_ref, audit_ref = session.get("latest_handoff_ref"), session.get("latest_audit_ref")
        if not isinstance(handoff_ref, str) or not isinstance(audit_ref, str):
            raise JetVpnSessionDeliveryError("Existing session references are incomplete.")
        return handoff_ref, audit_ref
    raise JetVpnSessionDeliveryError("Inbox task is not in an eligible claim or resume state.")


def _create_recovery_bundle(state_root: Path, expected_head: str, bundle_path: str | Path) -> str | None:
    local_head = _git(state_root, "rev-parse", "HEAD")
    if local_head == expected_head:
        return None
    if not SHA_RE.fullmatch(expected_head) or not SHA_RE.fullmatch(local_head):
        raise JetVpnSessionDeliveryError("Cannot bundle an unverified local state commit.")
    target = Path(bundle_path)
    target.parent.mkdir(parents=True, exist_ok=True)
    created = subprocess.run(
        ["git", "bundle", "create", str(target), "HEAD", "^" + expected_head],
        cwd=state_root, text=True, capture_output=True, check=False, shell=False,
    )
    if created.returncode:
        raise JetVpnSessionDeliveryError("Could not preserve the unpushed central state commit.")
    verified = subprocess.run(
        ["git", "bundle", "verify", str(target)],
        cwd=state_root, text=True, capture_output=True, check=False, shell=False,
    )
    if verified.returncode:
        raise JetVpnSessionDeliveryError("Central state recovery bundle failed verification.")
    return str(target)


def prepare_and_persist_session(
    *, project_root: str | Path, state_root: str | Path,
    central_code_root: str | Path, event: dict[str, Any],
    lease_artifact: dict[str, Any], expected_run_id: int,
    expected_run_attempt: int, now: str,
    recovery_bundle_path: str | Path | None = None,
) -> dict[str, Any]:
    """Validate, prepare, and persist one JET VPN task session; fail closed."""
    if lease_artifact.get("status") == "blocked":
        return {
            "status": "blocked", "reason": lease_artifact.get("reason", "lease_not_verified"),
            "project_lifecycle": lease_artifact.get("project_lifecycle"),
            "workspace_prepared": False, "state_persisted": False,
            "code_executed": False, "patch_applied": False,
        }
    if lease_artifact.get("status") != "verified" or not isinstance(lease_artifact.get("handoff"), dict):
        raise JetVpnSessionDeliveryError("A verified claim/renew schema-3 handoff artifact is required.")
    project = _real_git_root(project_root, "JET VPN checkout")
    state = _real_git_root(state_root, "Central task-inbox checkout")
    code_root = Path(central_code_root)
    if code_root.is_symlink() or not code_root.is_dir():
        raise JetVpnSessionDeliveryError("Pinned central code checkout is missing or unsafe.")
    central_src = code_root / "src"
    if central_src.is_symlink() or not central_src.is_dir():
        raise JetVpnSessionDeliveryError("Pinned central source package is missing or unsafe.")
    sys.path.insert(0, str(central_src))
    from jet_ai_control_plane.github_issue_intake import load_project_configuration
    from jet_ai_control_plane.handoff_contract import validate_schema3_handoff
    from jet_ai_control_plane.project_namespace import validate_project_binding
    from jet_ai_control_plane.project_registry import manifest_digest
    from jet_ai_control_plane.session_state_persistence import (\n        SessionPersistenceError, persist_task_session_state,\n    )
    from jet_ai_control_plane.task_session import prepare_human_task_session
    if project == state or project in state.parents or state in project.parents:
        raise JetVpnSessionDeliveryError("Project and central state checkouts must be separate trees.")
    if _git(state, "branch", "--show-current") != "task-inbox":
        raise JetVpnSessionDeliveryError("Central state checkout must be on task-inbox.")
    if _git(state, "status", "--porcelain", "--untracked-files=all"):
        raise JetVpnSessionDeliveryError("Central task-inbox checkout is dirty.")
    expected_state_head = _git(state, "rev-parse", "HEAD")
    if not SHA_RE.fullmatch(expected_state_head):
        raise JetVpnSessionDeliveryError("Central task-inbox head is malformed.")

    handoff = lease_artifact["handoff"]
    try:
        validated = validate_schema3_handoff(handoff, repository_full_name=REPOSITORY_FULL_NAME)
        binding = validate_project_binding(validated["project_binding"])
    except Exception as exc:
        raise JetVpnSessionDeliveryError("Schema-3 handoff failed the shared central contract.") from exc
    task, lease_record = validated["task"], validated["lease_record"]
    issue, workflow = handoff.get("issue"), handoff.get("workflow")
    if (
        handoff.get("source") != "github-issue" or not isinstance(issue, dict)
        or not isinstance(workflow, dict) or isinstance(issue.get("number"), bool)
        or not isinstance(issue.get("number"), int)
        or isinstance(workflow.get("run_id"), bool) or workflow.get("run_id") != expected_run_id
        or isinstance(workflow.get("run_attempt"), bool) or workflow.get("run_attempt") != expected_run_attempt
        or handoff.get("handoff_id") != (
            "issue-" + str(issue.get("number")) + "-run-" + str(expected_run_id)
            + "-attempt-" + str(expected_run_attempt)
        )
    ):
        raise JetVpnSessionDeliveryError("Handoff Issue/workflow provenance does not match this workflow run.")
    if (
        binding.get("project_id") != PROJECT_ID or binding.get("repository_id") != REPOSITORY_ID
        or binding.get("repository_full_name") != REPOSITORY_FULL_NAME
        or task.get("task_id") != lease_artifact.get("task_id")
        or issue.get("number") != lease_artifact.get("issue_number")
        or lease_record.get("base_sha") != lease_artifact.get("result", {}).get("base_sha")
    ):
        raise JetVpnSessionDeliveryError("Handoff does not match the fixed JET VPN task and lease identity.")
    repo_metadata = event.get("repository") if isinstance(event, dict) else None
    if not isinstance(repo_metadata, dict) or repo_metadata.get("full_name") != REPOSITORY_FULL_NAME:
        raise JetVpnSessionDeliveryError("Workflow event has no trusted JET VPN repository metadata.")

    configured_root = os.environ.get("JET_AI_CENTRAL_PROJECT_ROOT")
    try:
        os.environ.pop("JET_AI_CENTRAL_PROJECT_ROOT", None)
        schema, manifests = load_project_configuration(state)
        os.environ["JET_AI_CENTRAL_PROJECT_ROOT"] = str(code_root)
        code_schema, code_manifests = load_project_configuration(code_root)
    finally:
        if configured_root is None:
            os.environ.pop("JET_AI_CENTRAL_PROJECT_ROOT", None)
        else:
            os.environ["JET_AI_CENTRAL_PROJECT_ROOT"] = configured_root
    state_digests = {item.get("project_id"): manifest_digest(item) for item in manifests}
    code_digests = {item.get("project_id"): manifest_digest(item) for item in code_manifests}
    if schema != code_schema or state_digests != code_digests:
        raise JetVpnSessionDeliveryError("Central task-inbox registry snapshot is stale relative to pinned central code.")
    matches = [item for item in manifests if item.get("project_id") == PROJECT_ID]
    if len(matches) != 1:
        raise JetVpnSessionDeliveryError("Central state must contain exactly one JET VPN manifest.")
    manifest = matches[0]
    if manifest.get("lifecycle") != "active":
        return {
            "status": "blocked", "reason": "project_not_active",
            "project_lifecycle": manifest.get("lifecycle"),
            "workspace_prepared": False, "state_persisted": False,
            "code_executed": False, "patch_applied": False,
        }
    if manifest_digest(manifest) != binding.get("manifest_sha256"):
        raise JetVpnSessionDeliveryError("Central manifest no longer matches the task binding.")
    if lease_artifact.get("operation") not in {"claim", "renew"}:
        raise JetVpnSessionDeliveryError("Only claim or renew handoffs can prepare a task session.")

    issue_body = event.get("issue", {}).get("body", "")
    if not isinstance(issue_body, str):
        raise JetVpnSessionDeliveryError("GitHub Issue body is unavailable.")
    if (
        issue.get("body_sha256") != hashlib.sha256(issue_body.encode("utf-8")).hexdigest()
        or issue.get("url") != "https://github.com/" + REPOSITORY_FULL_NAME + "/issues/" + str(issue["number"])
        or issue["number"] != event.get("issue", {}).get("number")
    ):
        raise JetVpnSessionDeliveryError("Handoff Issue fingerprint does not match the live event.")

    if _git(project, "status", "--porcelain", "--untracked-files=all"):
        raise JetVpnSessionDeliveryError("JET VPN checkout is dirty; refusing exact-base preparation.")
    base_sha = lease_record["base_sha"]
    _git(project, "cat-file", "-e", base_sha + "^{commit}")
    if _git(project, "rev-parse", "HEAD") != base_sha:
        _git(project, "checkout", "--detach", base_sha)
    if _git(project, "rev-parse", "HEAD") != base_sha:
        raise JetVpnSessionDeliveryError("JET VPN checkout did not reach the exact lease base SHA.")

    previous_handoff_ref, previous_audit_ref = _read_inbox_session(
        state, binding=binding, issue_number=issue["number"], task_id=task["task_id"],
    )
    source_paths = derive_source_paths(
        project_root=project, source_revision=base_sha, task=task, manifest=manifest,
    )
    session = prepare_human_task_session(
        project_root=project, state_root=state, manifest=manifest,
        schema=schema, existing_manifests=[item for item in manifests if item.get("project_id") != PROJECT_ID],
        handoff=handoff, repository_metadata=repo_metadata, source_paths=source_paths,
        previous_handoff_ref=previous_handoff_ref, previous_audit_ref=previous_audit_ref, now=now,
    )
    try:
        persistence = persist_task_session_state(
            state_root=state, expected_head=expected_state_head, repository_id=REPOSITORY_ID,
            issue_number=issue["number"], project_id=PROJECT_ID,
            manifest_sha256=binding["manifest_sha256"], source_revision=base_sha,
            task_id=task["task_id"], handoff_ref=session["handoff_ref"],
            audit_ref=session["audit_ref"], push=True,
        )
    except SessionPersistenceError as exc:
        bundle = _create_recovery_bundle(state, expected_state_head, recovery_bundle_path) if recovery_bundle_path else None
        return {
            "status": "persistence_failed", "project_id": PROJECT_ID, "repository_id": REPOSITORY_ID,
            "task_id": task["task_id"], "issue_number": issue["number"], "error": str(exc),
            "local_state_commit": _git(state, "rev-parse", "HEAD"), "recovery_bundle": bundle,
            "code_executed": False, "patch_applied": False,
        }
    return {
        "status": "human_session_prepared", "project_id": PROJECT_ID, "repository_id": REPOSITORY_ID,
        "task_id": task["task_id"], "issue_number": issue["number"], "base_sha": base_sha,
        "workspace": session["workspace"], "context_sha256": session["context_sha256"],
        "handoff_ref": session["handoff_ref"], "audit_ref": session["audit_ref"],
        "inbox_update": session["inbox_update"], "persistence": persistence,
        "context": session["context"], "code_executed": False, "patch_applied": False,
        "committed": True, "pushed": persistence.get("pushed") is True,
    }


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--project-root", required=True)
    parser.add_argument("--state-root", required=True)
    parser.add_argument("--central-code-root", required=True)
    parser.add_argument("--event-file", required=True)
    parser.add_argument("--lease-artifact", required=True)
    parser.add_argument("--output", required=True)
    parser.add_argument("--run-id", required=True, type=int)
    parser.add_argument("--run-attempt", required=True, type=int)
    parser.add_argument("--recovery-bundle")
    args = parser.parse_args(argv)
    try:
        event = json.loads(Path(args.event_file).read_text(encoding="utf-8"))
        artifact = json.loads(Path(args.lease_artifact).read_text(encoding="utf-8"))
        result = prepare_and_persist_session(
            project_root=args.project_root, state_root=args.state_root,
            central_code_root=args.central_code_root, event=event, lease_artifact=artifact,
            expected_run_id=args.run_id, expected_run_attempt=args.run_attempt,
            now=datetime.now(timezone.utc).isoformat().replace("+00:00", "Z"),
            recovery_bundle_path=args.recovery_bundle,
        )
        target = Path(args.output)
        target.parent.mkdir(parents=True, exist_ok=True)
        temporary = target.with_suffix(target.suffix + ".tmp")
        temporary.write_text(json.dumps(result, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
        temporary.replace(target)
    except (OSError, UnicodeError, json.JSONDecodeError, JetVpnSessionDeliveryError, ValueError) as exc:
        parser.error(str(exc))
    print("JET VPN session delivery status: " + result["status"] + ".")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
