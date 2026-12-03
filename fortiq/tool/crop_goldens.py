"""Crops a region from two PNGs and writes enlarged copies for inspection.

Usage::

    python tool/crop_goldens.py OLD.png NEW.png X Y W H [--scale N] [--out DIR]
"""
from __future__ import annotations

import pathlib
import sys

import numpy as np

from compare_goldens import read_png


def save_png(path: pathlib.Path, array: np.ndarray) -> None:
    """Writes an RGB array as a PNG without third-party dependencies."""
    import struct
    import zlib

    height, width, _ = array.shape
    raw = bytearray()
    for row in array:
        raw.append(0)
        raw.extend(row.tobytes())

    def chunk(kind: bytes, payload: bytes) -> bytes:
        return (
            struct.pack(">I", len(payload))
            + kind
            + payload
            + struct.pack(">I", zlib.crc32(kind + payload) & 0xFFFFFFFF)
        )

    header = struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0)
    data = (
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR", header)
        + chunk(b"IDAT", zlib.compress(bytes(raw), 9))
        + chunk(b"IEND", b"")
    )
    path.write_bytes(data)


def main(argv: list[str]) -> int:
    if len(argv) < 7:
        print(__doc__)
        return 2
    scale = 4
    out = pathlib.Path("test/failures")
    args = list(argv[1:])
    if "--scale" in args:
        index = args.index("--scale")
        scale = int(args[index + 1])
        args = args[:index] + args[index + 2 :]
    if "--out" in args:
        index = args.index("--out")
        out = pathlib.Path(args[index + 1])
        args = args[:index] + args[index + 2 :]

    old_path, new_path = pathlib.Path(args[0]), pathlib.Path(args[1])
    x, y, w, h = (int(value) for value in args[2:6])

    out.mkdir(parents=True, exist_ok=True)
    for label, path in (("old", old_path), ("new", new_path)):
        image = read_png(path)[y : y + h, x : x + w]
        enlarged = np.repeat(np.repeat(image, scale, axis=0), scale, axis=1)
        target = out / f"crop_{label}_{path.stem}.png"
        save_png(target, enlarged)
        print(f"wrote {target} ({enlarged.shape[1]}x{enlarged.shape[0]})")
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
