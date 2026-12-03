"""Hash-compare two source trees and report differing files.

Usage::

    python tool/hash_compare.py OLD_ROOT NEW_ROOT [subpath ...]
"""

from __future__ import annotations

import hashlib
import pathlib
import sys


def digest(path: pathlib.Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def walk(root: pathlib.Path):
    for path in sorted(root.rglob("*")):
        if path.is_file():
            yield path


def main(argv: list[str]) -> int:
    if len(argv) < 3:
        print(__doc__)
        return 2
    old_root = pathlib.Path(argv[1])
    new_root = pathlib.Path(argv[2])
    subpaths = argv[3:] or ["."]

    for sub in subpaths:
        old_dir = old_root / sub
        new_dir = new_root / sub
        old_files = {p.relative_to(old_dir) for p in walk(old_dir)} if old_dir.exists() else set()
        new_files = {p.relative_to(new_dir) for p in walk(new_dir)} if new_dir.exists() else set()

        for relative in sorted(old_files - new_files):
            print(f"ONLY-OLD {sub}/{relative}")
        for relative in sorted(new_files - old_files):
            print(f"ONLY-NEW {sub}/{relative}")
        for relative in sorted(old_files & new_files):
            old_path = old_dir / relative
            new_path = new_dir / relative
            if old_path.stat().st_size != new_path.stat().st_size:
                print(f"DIFF     {sub}/{relative} (size)")
            elif digest(old_path) != digest(new_path):
                print(f"DIFF     {sub}/{relative} (content)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
