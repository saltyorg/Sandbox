#!/usr/bin/env python3

"""Check that the conformance defaults case lists every role with role metadata.

.github/conformance/defaults.yml expects each Sandbox role's instances and locations with
an empty localhost.yml, so its roles must be exactly those with roles/*/meta/saltbox_role.yml.
Needs PyYAML, as Saltbox's conformance runner does.
"""

import argparse
import sys
from pathlib import Path

import yaml

REPOSITORY_DIR = Path(__file__).resolve().parent.parent


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Check that the conformance defaults case lists every role with metadata."
    )
    parser.add_argument("--roles-dir", type=Path, default=REPOSITORY_DIR / "roles")
    parser.add_argument(
        "--case",
        type=Path,
        default=REPOSITORY_DIR / ".github" / "conformance" / "defaults.yml",
    )
    return parser.parse_args()


def main() -> int:
    args = parse_args()
    with_metadata = {
        path.parent.parent.name
        for path in args.roles_dir.glob("*/meta/saltbox_role.yml")
    }
    case = yaml.safe_load(args.case.read_text(encoding="utf-8"))
    expected = set((case or {}).get("expect") or {})
    missing = sorted(with_metadata - expected)
    extra = sorted(expected - with_metadata)
    for role in missing:
        print(f"{args.case.name}: missing {role}, which has role metadata")
    for role in extra:
        print(f"{args.case.name}: lists {role}, which has no role metadata")
    if missing or extra:
        return 1
    print(f"{args.case.name} lists all {len(expected)} roles with role metadata")
    return 0


if __name__ == "__main__":
    sys.exit(main())
