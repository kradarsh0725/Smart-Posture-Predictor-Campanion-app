#!/usr/bin/env python3

import os
import argparse
from pathlib import Path


def count_lines(file_path: Path) -> int:
    """Count the number of lines in a file."""
    try:
        with open(file_path, "r", encoding="utf-8", errors="ignore") as f:
            return sum(1 for _ in f)
    except (OSError, PermissionError) as e:
        print(f"  [warning] Could not read '{file_path}': {e}")
        return 0


def search_and_count(directory: str, extensions: list[str]) -> int:
    """
    Recursively search a directory for files matching the given extensions,
    print per-file line counts, and return the grand total.
    """
    root = Path(directory).resolve()

    if not root.exists():
        raise FileNotFoundError(f"Directory not found: '{directory}'")
    if not root.is_dir():
        raise NotADirectoryError(f"Not a directory: '{directory}'")

    # Normalise extensions — ensure each starts with a dot and is lowercase
    normalised = {
        ext if ext.startswith(".") else f".{ext}"
        for ext in extensions
    }

    print(f"\nSearching in : {root}")
    print(f"Extensions   : {', '.join(sorted(normalised))}")
    print("-" * 60)

    total_lines = 0
    total_files = 0

    for file_path in sorted(root.rglob("*")):
        if file_path.is_file() and file_path.suffix.lower() in normalised:
            lines = count_lines(file_path)
            relative = file_path.relative_to(root)
            print(f"  {lines:>8,}  {relative}")
            total_lines += lines
            total_files += 1

    print("-" * 60)
    print(f"  Files found : {total_files:,}")
    print(f"  Total lines : {total_lines:,}")
    print()

    return total_lines


def main():
    parser = argparse.ArgumentParser(
        description="Recursively count lines in files of given type(s) within a directory."
    )
    parser.add_argument(
        "directory",
        help="Root directory to search (e.g. ./src)",
    )
    parser.add_argument(
        "extensions",
        nargs="+",
        help="One or more file extensions to include (e.g. py js ts)",
    )

    args = parser.parse_args()

    try:
        search_and_count(args.directory, args.extensions)
    except (FileNotFoundError, NotADirectoryError) as e:
        print(f"Error: {e}")
        raise SystemExit(1)


if __name__ == "__main__":
    main()