# Phase 3 Build Fix 2

This patch addresses issues identified from the Windows `flutter analyze` and `flutter test` log.

## Source changes
- Updated the shell navigation semantics test to inspect `flagsCollection.isSelected` using `Tristate`, avoiding the deprecated `hasFlag` API and the unavailable `SemanticsFlag` symbol through the test imports.
- Added `super.key` to public Profession widgets missing key parameters.
- Removed analyzer-confirmed unused imports in the refactored Foundation and Profession files.
- Updated the Foundation palette import to `package:material_ui/material_ui.dart`.
- Simplified `ProfessionPresetTreeService` constructor initialization using initializing formals.

## Important: clean extraction
The Phase 3 source archive does not contain `lib/l10n` or `l10n.yaml`. If an older project folder was reused as the extraction destination, ZIP extraction overlays files and does not delete files removed from the archive. Extract this archive to a new empty folder, or manually remove the stale `lib/l10n` directory and root `l10n.yaml` from the existing working tree.

## Verification limitation
This patch has not been compiled or tested with Flutter in the build environment. Run `dart format`, `flutter analyze`, and `flutter test` locally before accepting it.
