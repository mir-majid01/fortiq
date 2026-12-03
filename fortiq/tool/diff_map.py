"""Prints an ASCII map of changed pixels for a region of two PNGs.

Usage::

    python tool/diff_map.py OLD.png NEW.png X Y W H
"""
from __future__ import annotations

import sys
from pathlib import Path

import numpy as np

from compare_goldens import read_png


def main(argv: list[str]) -> int:
    if len(argv) < 7:
        print(__doc__)
        return 2
    old = read_png(Path(argv[1]))
    new = read_png(Path(argv[2]))
    x, y, w, h = (int(value) for value in argv[3:7])

    delta = np.abs(old.astype(np.int16) - new.astype(np.int16)).max(axis=2)
    region_old = old[y : y + h, x : x + w]
    region_new = new[y : y + h, x : x + w]
    region_delta = delta[y : y + h, x : x + w]

    for row in range(h):
        line = []
        for col in range(w):
            value = int(region_delta[row, col])
            if value == 0:
                line.append(".")
            elif value <= 2:
                line.append("-")
            elif value <= 8:
                line.append("+")
            else:
                line.append("#")
        print(f"{y + row:4d} " + "".join(line))

    print("\nlegend: . same  - delta<=2  + delta<=8  # delta>8")
    print("\nold vs new samples for changed pixels:")
    ys, xs = np.nonzero(region_delta)
    for index in range(0, len(xs), max(1, len(xs) // 20)):
        row, col = int(ys[index]), int(xs[index])
        print(
            f"  ({x + col:4d},{y + row:4d}) {tuple(int(v) for v in region_old[row, col])}"
            f" -> {tuple(int(v) for v in region_new[row, col])}"
        )
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
