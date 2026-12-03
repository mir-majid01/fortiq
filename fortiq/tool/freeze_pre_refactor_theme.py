"""Freezes the pre-refactor theme source used by the theme contract generator.

The 2026-12-02 theme pass deleted `lib/app/theme/app_colors.dart` and replaced
the static typography class with a context-driven extension. The two files
under `tool/fixtures/pre-refactor-theme` are the approved pre-refactor
originals, kept verbatim as `.txt` so the Dart analyzer never sees a second
copy of the old classes.

Usage::

    python tool/freeze_pre_refactor_theme.py [git-ref]

The default git ref is `HEAD` of the published repository, which still carries
the pre-refactor files in its history.
"""

import pathlib
import subprocess
import sys

HERE = pathlib.Path(__file__).resolve().parent
FIXTURE = HERE / "fixtures" / "pre-refactor-theme"
REPO = HERE.parent.parent
FILES = {
    "app_colors.dart": "app_colors.dart.txt",
    "app_typography.dart": "app_typography.dart.txt",
}


def main(argv: list[str]) -> int:
    ref = argv[1] if len(argv) > 1 else "HEAD"
    for source_name, target_name in FILES.items():
        try:
            content = subprocess.check_output(
                [
                    "git",
                    "-C",
                    str(REPO),
                    "show",
                    f"{ref}:fortiq/lib/app/theme/{source_name}",
                ],
                text=True,
                encoding="utf-8",
            )
        except (subprocess.CalledProcessError, FileNotFoundError) as error:
            print(
                f"could not read {source_name} from {ref}: {error}",
                file=sys.stderr,
            )
            return 1
        FIXTURE.mkdir(parents=True, exist_ok=True)
        (FIXTURE / target_name).write_text(content, encoding="utf-8")
        print(f"wrote {FIXTURE / target_name}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
