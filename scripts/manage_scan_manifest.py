#!/usr/bin/env python3
import argparse
import json
import uuid
from datetime import datetime, timezone
from pathlib import Path


def now() -> str:
    return datetime.now(timezone.utc).isoformat().replace("+00:00", "Z")


def read_manifest(path: Path) -> dict:
    with path.open("r", encoding="utf-8") as handle:
        return json.load(handle)


def write_manifest(path: Path, payload: dict) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("w", encoding="utf-8") as handle:
        json.dump(payload, handle, indent=2, ensure_ascii=False)
        handle.write("\n")


def handle_init(args: argparse.Namespace) -> int:
    manifest_path = Path(args.manifest_path)
    payload = {
        "run_id": args.run_id or str(uuid.uuid4()),
        "repo_root": args.repo_root,
        "repo_commit": args.repo_commit,
        "model": args.model,
        "effort": args.effort,
        "permission_mode": args.permission_mode,
        "prompt_version": args.prompt_version,
        "started_at": now(),
        "status": "running",
        "final_notes": [],
        "stages": [],
    }
    write_manifest(manifest_path, payload)
    return 0


def handle_stage(args: argparse.Namespace) -> int:
    manifest_path = Path(args.manifest_path)
    payload = read_manifest(manifest_path)
    payload.setdefault("stages", []).append(
        {
            "name": args.name,
            "prompt_file": args.prompt_file,
            "artifact_path": args.artifact_path,
            "schema_path": args.schema_path,
            "log_path": args.log_path,
            "allowed_tools": args.allowed_tools,
            "status": args.status,
            "attempt": args.attempt,
            "ended_at": now(),
            "validation_errors": args.validation_error or [],
            "notes": args.note or [],
        }
    )
    write_manifest(manifest_path, payload)
    return 0


def handle_finalize(args: argparse.Namespace) -> int:
    manifest_path = Path(args.manifest_path)
    payload = read_manifest(manifest_path)
    payload["status"] = args.status
    payload["ended_at"] = now()
    payload["final_notes"] = args.note or []
    write_manifest(manifest_path, payload)
    return 0


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description="Create and update the staged audit run manifest."
    )
    subparsers = parser.add_subparsers(dest="command", required=True)

    init_parser = subparsers.add_parser("init")
    init_parser.add_argument("manifest_path")
    init_parser.add_argument("--repo-root", required=True)
    init_parser.add_argument("--repo-commit", required=True)
    init_parser.add_argument("--model", required=True)
    init_parser.add_argument("--effort", required=True)
    init_parser.add_argument("--permission-mode", required=True)
    init_parser.add_argument("--prompt-version", required=True)
    init_parser.add_argument("--run-id")
    init_parser.set_defaults(func=handle_init)

    stage_parser = subparsers.add_parser("stage")
    stage_parser.add_argument("manifest_path")
    stage_parser.add_argument("--name", required=True)
    stage_parser.add_argument("--prompt-file", required=True)
    stage_parser.add_argument("--artifact-path", required=True)
    stage_parser.add_argument("--schema-path", required=True)
    stage_parser.add_argument("--log-path", required=True)
    stage_parser.add_argument("--allowed-tools", required=True)
    stage_parser.add_argument("--status", required=True)
    stage_parser.add_argument("--attempt", type=int, required=True)
    stage_parser.add_argument("--validation-error", action="append")
    stage_parser.add_argument("--note", action="append")
    stage_parser.set_defaults(func=handle_stage)

    finalize_parser = subparsers.add_parser("finalize")
    finalize_parser.add_argument("manifest_path")
    finalize_parser.add_argument("--status", required=True)
    finalize_parser.add_argument("--note", action="append")
    finalize_parser.set_defaults(func=handle_finalize)

    return parser


def main() -> int:
    parser = build_parser()
    args = parser.parse_args()
    return args.func(args)


if __name__ == "__main__":
    raise SystemExit(main())
