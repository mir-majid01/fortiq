"""Reports exactly which pixels changed between two PNGs, with no tolerance.

Used to diagnose subtle golden drift: prints the changed row/column bands and
a sample of before/after colours so the cause can be identified without an
image editor.

Usage::

    python tool/diff_goldens.py OLD.png NEW.png [--sample N]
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
    sample = 12
    if "--sample" in argv:
        index = argv.index("--sample")
        sample = int(argv[index + 1])
        argv = argv[:index] + argv[index + 2 :]

    old = read_png(Path(argv[1]))
    new = read_png(Path(argv[2]))
    if old.shape != new.shape:
        print(f"size changed {old.shape} -> {new.shape}")
        return 1

    delta = np.abs(old.astype(np.int16) - new.astype(np.int16)).max(axis=2)
    changed = delta > 0
    count = int(changed.sum())
    print(f"{Path(argv[1]).name}: {count}/{changed.size} pixels differ at any level")

    if count == 0:
        return 0

    rows = np.flatnonzero(changed.any(axis=1))
    columns = np.flatnonzero(changed.any(axis=0))
    print(
        f"  bounding box: x {columns[0]}..{columns[-1]}, y {rows[0]}..{rows[-1]}"
    )

    bands: list[tuple[int, int]] = []
    start = previous = int(rows[0])
    for row in rows[1:]:
        row = int(row)
        if row != previous + 1:
            bands.append((start, previous))
            start = row
        previous = row
    bands.append((start, previous))
    print("  changed row bands: " + ", ".join(f"{a}-{b}" for a, b in bands[:20]))

    ys, xs = np.nonzero(changed)
    print("  samples (x, y): old -> new")
    step = max(1, len(xs) // sample)
    for index in range(0, len(xs), step):
        if index // step >= sample:
            break
        x, y = int(xs[index]), int(ys[index])
        print(
            f"    ({x:4d},{y:4d}) {tuple(old[y, x])} -> {tuple(new[y, x])}"
            f"  delta {int(delta[y, x])}"
        )
    return 1


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
