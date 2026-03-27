#!/usr/bin/env python3
import argparse
import re
import sys
from pathlib import Path


HEADING_PATTERN = re.compile(r"^##\s+.+$")


def load_text(path: Path) -> str:
    try:
        return path.read_text(encoding="utf-8")
    except FileNotFoundError:
        print(f"File not found: {path}", file=sys.stderr)
        raise SystemExit(1)


def extract_required_headings(template_text: str) -> list[str]:
    return [line.strip() for line in template_text.splitlines() if HEADING_PATTERN.match(line)]


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Validate that the final Markdown report contains the required sections."
    )
    parser.add_argument("report_path", help="Path to the generated report")
    parser.add_argument("template_path", help="Path to the report template")
    args = parser.parse_args()

    report_path = Path(args.report_path)
    template_path = Path(args.template_path)

    report_text = load_text(report_path)
    template_text = load_text(template_path)

    missing = [
        heading for heading in extract_required_headings(template_text) if heading not in report_text
    ]

    if missing:
        print(f"Report validation failed for {report_path}:", file=sys.stderr)
        for heading in missing:
            print(f"- missing required section heading {heading!r}", file=sys.stderr)
        return 1

    print(
        f"Validated {report_path} against required headings from {template_path}."
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
