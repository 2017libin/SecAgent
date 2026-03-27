#!/usr/bin/env python3
import argparse
import json
import sys
from pathlib import Path


def describe_path(path: list[str]) -> str:
    if not path:
        return "$"
    return "$" + "".join(path)


def is_number(value: object) -> bool:
    return isinstance(value, (int, float)) and not isinstance(value, bool)


def validate(value: object, schema: dict, path: list[str], errors: list[str]) -> None:
    expected_type = schema.get("type")

    if "enum" in schema and value not in schema["enum"]:
        errors.append(
            f"{describe_path(path)}: expected one of {schema['enum']}, got {value!r}"
        )
        return

    if expected_type == "object":
        if not isinstance(value, dict):
            errors.append(
                f"{describe_path(path)}: expected object, got {type(value).__name__}"
            )
            return

        required = schema.get("required", [])
        for key in required:
            if key not in value:
                errors.append(f"{describe_path(path)}: missing required key {key!r}")

        properties = schema.get("properties", {})
        if schema.get("additionalProperties") is False:
            for key in value:
                if key not in properties:
                    errors.append(
                        f"{describe_path(path)}: unexpected key {key!r} not allowed by schema"
                    )

        for key, child_schema in properties.items():
            if key in value:
                validate(value[key], child_schema, path + [f".{key}"], errors)
        return

    if expected_type == "array":
        if not isinstance(value, list):
            errors.append(
                f"{describe_path(path)}: expected array, got {type(value).__name__}"
            )
            return

        min_items = schema.get("minItems")
        if min_items is not None and len(value) < min_items:
            errors.append(
                f"{describe_path(path)}: expected at least {min_items} item(s), got {len(value)}"
            )

        item_schema = schema.get("items")
        if item_schema:
            for index, item in enumerate(value):
                validate(item, item_schema, path + [f"[{index}]"], errors)
        return

    if expected_type == "string":
        if not isinstance(value, str):
            errors.append(
                f"{describe_path(path)}: expected string, got {type(value).__name__}"
            )
            return

        min_length = schema.get("minLength")
        if min_length is not None and len(value) < min_length:
            errors.append(
                f"{describe_path(path)}: expected minLength {min_length}, got {len(value)}"
            )
        return

    if expected_type == "number":
        if not is_number(value):
            errors.append(
                f"{describe_path(path)}: expected number, got {type(value).__name__}"
            )
            return

        minimum = schema.get("minimum")
        if minimum is not None and value < minimum:
            errors.append(
                f"{describe_path(path)}: expected >= {minimum}, got {value}"
            )

        maximum = schema.get("maximum")
        if maximum is not None and value > maximum:
            errors.append(
                f"{describe_path(path)}: expected <= {maximum}, got {value}"
            )
        return

    if expected_type == "integer":
        if not isinstance(value, int) or isinstance(value, bool):
            errors.append(
                f"{describe_path(path)}: expected integer, got {type(value).__name__}"
            )
            return

        minimum = schema.get("minimum")
        if minimum is not None and value < minimum:
            errors.append(
                f"{describe_path(path)}: expected >= {minimum}, got {value}"
            )

        maximum = schema.get("maximum")
        if maximum is not None and value > maximum:
            errors.append(
                f"{describe_path(path)}: expected <= {maximum}, got {value}"
            )
        return

    if expected_type is None:
        return

    errors.append(
        f"{describe_path(path)}: unsupported schema type {expected_type!r} in validator"
    )


def load_json(path: Path) -> object:
    try:
        with path.open("r", encoding="utf-8") as handle:
            return json.load(handle)
    except FileNotFoundError:
        print(f"File not found: {path}", file=sys.stderr)
        raise SystemExit(1)
    except json.JSONDecodeError as exc:
        print(f"Invalid JSON in {path}: {exc}", file=sys.stderr)
        raise SystemExit(1)


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Validate a JSON artifact against the repository schema subset."
    )
    parser.add_argument("schema_path", help="Path to the JSON schema file")
    parser.add_argument("artifact_path", help="Path to the JSON artifact file")
    args = parser.parse_args()

    schema_path = Path(args.schema_path)
    artifact_path = Path(args.artifact_path)

    schema = load_json(schema_path)
    artifact = load_json(artifact_path)

    errors: list[str] = []
    validate(artifact, schema, [], errors)

    if errors:
        print(
            f"Validation failed for {artifact_path} against {schema_path}:",
            file=sys.stderr,
        )
        for error in errors:
            print(f"- {error}", file=sys.stderr)
        return 1

    if isinstance(artifact, list):
        print(
            f"Validated {artifact_path} against {schema_path} with {len(artifact)} item(s)."
        )
    else:
        print(f"Validated {artifact_path} against {schema_path}.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
