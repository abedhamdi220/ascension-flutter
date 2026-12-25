# Phase 3 Compiler and Lint Fixes

This corrective patch addresses the reported issues without changing feature behavior.

## Changes

- Added the `app_theme.dart` import to `OnboardingScreen`, which brings the existing `AppPaletteContext` extension (`BuildContext.palette`) into scope.
- Corrected the `SkillTreeOverviewHero` child construction to use the declared `SkillTreeProgressRing` class name.
- Added `super.key` to the constructors of the three public widgets in `skill_tree_widgets.dart`:
  - `SkillTreeOverviewHero`
  - `SkillTreeProgressRing`
  - `SkillTreeNodeCard`

## Verification

- Verified that every `context.palette` usage in the project imports `app_theme.dart`.
- Verified that no `_SkillTreeProgressRing` reference remains and that the declared class is referenced.
- Verified that all three public widget constructors expose the optional `key` parameter.
- Flutter/Dart SDK was not available in the patching environment; `dart format`, `flutter analyze`, `flutter test`, and an Android build must still be run locally.
