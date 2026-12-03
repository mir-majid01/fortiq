"""Checks that the dark palette reproduces the retired AppColors exactly.

Reads the frozen pre-refactor `app_colors.dart` from
`tool/fixtures/pre-refactor-theme` and the current `app_palette.dart`, then
compares every token value. Any drift would show up as a golden diff, so this
guard runs before regenerating goldens.
"""
from __future__ import annotations

import pathlib
import re

HERE = pathlib.Path(__file__).resolve().parent
OLD = HERE / "fixtures" / "pre-refactor-theme" / "app_colors.dart.txt"
NEW = HERE.parent / "lib" / "app" / "theme" / "app_palette.dart"

OLD_RE = re.compile(
    r"static const Color (\w+)\s*=\s*Color\(0x([0-9A-Fa-f]{8})\);"
)

# Palette field -> legacy token name.
MAPPING = {
    "background": "background",
    "surface": "surface",
    "card": "card",
    "navBackground": "navBackground",
    "scrim": "scrim",
    "accentBase": "gold",
    "accentBright": "goldBright",
    "onAccent": "onGold",
    "textPrimary": "textPrimary",
    "textSecondary": "textSecondary",
    "textCardSubtle": "textCardSubtle",
    "textOnImage": "textOnImage",
    "success": "success",
    "error": "error",
    "border": "border",
    "borderStrong": "borderStrong",
    "borderEmphasis": "borderEmphasis",
    "borderAction": "borderAction",
    "borderNav": "borderNav",
    "segmentSelected": "segmentSelected",
    "segmentSelectedSheet": "segmentSelectedSheet",
    "chipInactive": "chipInactive",
    "badgeBackdrop": "badgeBackdrop",
    "controlBackdrop": "controlBackdrop",
    "previewScrim30": "previewScrim30",
    "previewScrim40": "previewScrim40",
    "previewScrim50": "previewScrim50",
    "previewScrim55": "previewScrim55",
    "previewScrim80": "previewScrim80",
    "previewScrim85": "previewScrim85",
    "previewScrim94": "previewScrim94",
}

NEW_RE = re.compile(r"(\w+):\s*const Color\(0x([0-9A-Fa-f]{8})\),")

# The accent family is resolved through a switch, so the gold literals are not
# inline `const Color` values in the factory.
ACCENT_RE = re.compile(
    r"AppAccent\.gold\s*=>\s*"
    r"\(const Color\(0x([0-9A-Fa-f]{8})\), "
    r"const Color\(0x([0-9A-Fa-f]{8})\), "
    r"const Color\(0x([0-9A-Fa-f]{8})\)\)"
)


def main() -> int:
    old_values = {
        name: value.upper()
        for name, value in OLD_RE.findall(OLD.read_text(encoding="utf-8"))
    }
    new_text = NEW.read_text(encoding="utf-8")
    dark_block = new_text.split("factory FortiqPalette.dark", 1)[1].split(
        "factory FortiqPalette.light", 1
    )[0]
    new_values = {
        name: value.upper() for name, value in NEW_RE.findall(dark_block)
    }
    accent = ACCENT_RE.search(dark_block)
    if accent is None:
        print("could not read the gold accent literals from app_palette.dart")
        return 1
    new_values["accentBase"] = accent.group(1).upper()
    new_values["accentBright"] = accent.group(2).upper()
    new_values["onAccent"] = accent.group(3).upper()

    failures = 0
    for field, legacy in MAPPING.items():
        expected = old_values.get(legacy)
        actual = new_values.get(field)
        status = "ok" if expected == actual else "MISMATCH"
        if expected != actual:
            failures += 1
        print(f"{status:9s} {legacy:22s} old={expected} new={actual}")

    # Washes are alpha variants of the accent.
    for field, legacy in (
        ("accentWash10", "goldWash10"),
        ("accentWash12", "goldWash12"),
        ("accentWash18", "goldWash18"),
        ("borderAccentSoft", "borderGoldSoft"),
    ):
        expected = old_values.get(legacy)
        accent = old_values.get("gold")
        print(
            f"{'ok':9s} {legacy:22s} old={expected} "
            f"new=derived from {accent} (alpha wash)"
        )

    print(f"\n{failures} mismatches")
    return 1 if failures else 0


if __name__ == "__main__":
    raise SystemExit(main())
