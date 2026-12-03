"""Summarises pixel differences between two PNGs as row bands.

Prints each contiguous band of changed rows with the x-range, the number of
changed pixels and representative old/new colours so a regression can be
matched back to the widget that produced it.

Usage::

    python tool/diff_bands.py OLD.png NEW.png
"""

from __future__ import annotations

import sys
from pathlib import Path

import numpy as np

from compare_goldens import read_png


def main(argv: list[str]) -> int:
    if len(argv) < 3:
        print(__doc__)
        return 2
    old = read_png(Path(argv[1]))
    new = read_png(Path(argv[2]))
    if old.shape != new.shape:
        print(f"size mismatch: {old.shape} vs {new.shape}")
        return 1

    delta = np.abs(old.astype(np.int16) - new.astype(np.int16)).max(axis=2)
    changed = delta > 0
    rows = np.nonzero(changed.any(axis=1))[0]
    if rows.size == 0:
        print("no differences")
        return 0

    bands: list[tuple[int, int]] = []
    start = int(rows[0])
    previous = start
    for row in rows[1:]:
        row = int(row)
        if row != previous + 1:
            bands.append((start, previous))
            start = row
        previous = row
    bands.append((start, previous))

    total = int(changed.sum())
    print(f"{total} changed pixels, {len(bands)} row bands\n")
    for top, bottom in bands:
        region = changed[top : bottom + 1]
        columns = np.nonzero(region.any(axis=0))[0]
        count = int(region.sum())
        max_delta = int(delta[top : bottom + 1].max())
        row = (top + bottom) // 2
        col = int(columns[0])
        old_px = tuple(int(v) for v in old[row, col])
        new_px = tuple(int(v) for v in new[row, col])
        print(
            f"y {top:4d}-{bottom:<4d} x {int(columns[0]):3d}-{int(columns[-1]):3d} "
            f"count={count:<5d} maxd={max_delta:<3d} "
            f"sample({col},{row}) {old_px} -> {new_px}"
        )
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
