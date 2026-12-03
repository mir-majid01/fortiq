"""Prints horizontal ink runs for a row band in two PNGs.

Usage::

    python tool/ink_runs.py OLD.png NEW.png Y0 Y1 [threshold]
"""

from __future__ import annotations

import sys
from pathlib import Path

import numpy as np

from compare_goldens import read_png


def runs(image: np.ndarray, y0: int, y1: int, threshold: int):
    band = image[y0:y1]
    mask = band.max(axis=2) > threshold
    columns = mask.any(axis=0)
    out = []
    start = None
    for index, value in enumerate(columns):
        if value and start is None:
            start = index
        elif not value and start is not None:
            out.append((start, index - 1))
            start = None
    if start is not None:
        out.append((start, len(columns) - 1))
    return out


def main(argv: list[str]) -> int:
    if len(argv) < 5:
        print(__doc__)
        return 2
    old = read_png(Path(argv[1]))
    new = read_png(Path(argv[2]))
    y0, y1 = int(argv[3]), int(argv[4])
    threshold = int(argv[5]) if len(argv) > 5 else 40

    old_runs = runs(old, y0, y1, threshold)
    new_runs = runs(new, y0, y1, threshold)
    print(f"old runs ({len(old_runs)}): {old_runs}")
    print(f"new runs ({len(new_runs)}): {new_runs}")
    print(f"old shifted: {[r + (r[0] - old_runs[0][0]) for r in old_runs]}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
