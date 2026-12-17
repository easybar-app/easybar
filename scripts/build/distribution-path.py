#!/usr/bin/env python3
"""Validate the directory that bundling or cleanup may replace."""

import subprocess
import sys
from pathlib import Path


def distribution_path(root: Path, value: str) -> Path:
    """Resolve the output path and reject project inputs before any destructive operation."""
    candidate = root / value
    if candidate.is_symlink():
        raise ValueError("must not be a symbolic link")

    path = candidate.resolve()
    if path == path.parent:
        raise ValueError("must not be the filesystem root")
    if path == root or path in root.parents:
        raise ValueError("must not be the project root or one of its parents")
    if root not in path.parents:
        return path

    relative = path.relative_to(root)
    if relative.parts[0].casefold() == ".git":
        raise ValueError("must not be inside Git metadata")

    # Match tracked files even when case differs on a case-insensitive macOS volume.
    result = subprocess.run(
        ["git", "-C", str(root), "ls-files", "--", f":(icase,literal){relative}"],
        stdout=subprocess.PIPE,
        check=False,
    )
    if result.returncode:
        raise ValueError("could not be checked for tracked project files")
    if result.stdout:
        raise ValueError("contains tracked project files")
    return path


def main() -> int:
    """Print a validated path for the caller or fail without producing a path."""
    root = Path(__file__).resolve().parents[2]
    try:
        path = distribution_path(root, sys.argv[1])
    except (ValueError, OSError, RuntimeError) as error:
        print(f"Distribution directory {error}: {sys.argv[1]}", file=sys.stderr)
        return 2

    # Shell command substitution strips trailing newlines and could change the target.
    if str(path).endswith("\n"):
        print("Distribution directory must not end in a newline", file=sys.stderr)
        return 2

    print(path)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
