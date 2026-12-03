"""Repair the palette import path written by theme_codemod.py.

The first pass emitted `../../<n>lib/app/theme/app_palette.dart`; this
rewrites every such import to the correct relative path.
"""
from __future__ import annotations

import os
import pathlib
import re

ROOT = pathlib.Path("lib")
TARGET = "lib/app/theme/app_palette.dart"

pattern = re.compile(r"import '[^']*app_palette\.dart';")

fixed = 0
for path in sorted(ROOT.rglob("*.dart")):
    source = path.read_text(encoding="utf-8")
    rel = os.path.relpath(TARGET, path.parent).replace(os.sep, "/")
    replacement = f"import '{rel}';"
    new_source, count = pattern.subn(replacement, source)
    if count:
        path.write_text(new_source, encoding="utf-8")
        fixed += count
        print(f"{path}: {rel}")

print(f"\n{fixed} imports repaired")
