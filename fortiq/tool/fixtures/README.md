# Theme fixtures

`pre-refactor-theme/` holds the approved theme source **exactly as it was
before** the 2026-12-02 theme refactor:

- `app_colors.dart.txt` — the original `AppColors` token class.
- `app_typography.dart.txt` — the original static `TextStyle` definitions.

Both files are stored with a `.txt` suffix on purpose. The refactor deleted
`lib/app/theme/app_colors.dart` and replaced the static typography class with
`FortiqTypography`; keeping a second copy as a `.dart` file would put a
duplicate, dead class back into the analyzer's view of the package.

`tool/gen_theme_contract.py` reads these two files and regenerates
`test/theme_contract_test.dart`, the permanent regression test that locks all
35 approved colour tokens and 42 approved text styles. `tool/
freeze_pre_refactor_theme.py` refreshes the fixture from the published
repository's git history.

Regenerate and check:

```bash
cd fortiq
python tool/gen_theme_contract.py
flutter test test/theme_contract_test.dart
```
