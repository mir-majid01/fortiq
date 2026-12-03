"""One-shot codemod: migrate Fortiq screens from static colour/typography
tokens to the context-driven theme tokens.

- AppColors.X      -> context.palette.X
- AppTypography.X  -> context.typography.X
- app_colors.dart import -> app_palette.dart import

Run from the `fortiq` package root.
"""
from __future__ import annotations

import pathlib
import re

ROOT = pathlib.Path("lib")

# Files that are already written against the new token API.
SKIP = {
    pathlib.Path("lib/app/theme/app_palette.dart"),
    pathlib.Path("lib/app/theme/app_typography.dart"),
    pathlib.Path("lib/app/theme/app_theme.dart"),
    pathlib.Path("lib/app/theme/app_colors.dart"),
}

COLOR_RE = re.compile(r"\bAppColors\.")
TYPE_RE = re.compile(r"\bAppTypography\.")


def rel_import(from_file: pathlib.Path, target: str) -> str:
    """Relative import path from `from_file` to lib/<target>."""
    from_dir = from_file.parent
    target_path = pathlib.Path("lib") / target
    rel = pathlib.Path("../" * len(from_dir.parts)) / target_path
    return rel.as_posix()


def main() -> None:
    changed: list[tuple[str, int, int]] = []
    for path in sorted(ROOT.rglob("*.dart")):
        if path in SKIP:
            continue
        source = path.read_text(encoding="utf-8")
        original = source

        # `const BorderSide(color: AppColors.x)` cannot stay const once the
        # colour comes from the widget tree.
        source = re.sub(
            r"const\s+(BorderSide|Border\.all|Border|BoxDecoration)\(",
            r"\1(",
            source,
        )

        source = COLOR_RE.sub("context.palette.", source)
        source = TYPE_RE.sub("context.typography.", source)

        # Swap the retired colour import for the palette import.
        source = re.sub(
            r"import '[^']*app_colors\.dart';",
            f"import '{rel_import(path, 'app/theme/app_palette.dart')}';",
            source,
        )

        if source != original:
            path.write_text(source, encoding="utf-8")
            changed.append(
                (
                    str(path),
                    original.count("AppColors."),
                    original.count("AppTypography."),
                )
            )

    total_c = sum(c for _, c, _ in changed)
    total_t = sum(t for _, _, t in changed)
    for name, c, t in changed:
        print(f"{name}: colors={c} typography={t}")
    print(f"\n{len(changed)} files changed ({total_c} colours, {total_t} typography)")


if __name__ == "__main__":
    main()
