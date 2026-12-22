# Phase 5 — Focus: Recovery Result UI Refactor

## Scope

This patch reduces duplicated presentation code between `RecoverResultScreen`
and `RecoverResultSheet`. The full-screen route and bottom-sheet container
remain separate because their navigation, layout, scrolling, and progress-note
requirements are different.

## Changes

- Added `presentation/widgets/recover_result_widgets.dart` with shared widgets:
  - `RecoverResultTimeSummary`
  - `RecoverResultMetricCard`
  - `RecoverResultAttentionCard`
  - `RecoverResultDisclaimer`
- Centralized game-result title and attention-zone labels in the same
  presentation module.
- Moved `FocusZoneBar` from `screens/focus_sheets.dart` to
  `widgets/focus_zone_bar.dart`.
- Kept a compatibility export from `focus_sheets.dart`, preserving existing
  imports such as `FocusWarningSheet`.
- Updated `RecoverResultScreen` and `RecoverResultSheet` to consume the shared
  result widgets.
- Added shared-widget tests and a compatibility-export test.

## Preserved behavior

- `RecoverResultScreen.open`, `openOutcome`, route name, and navigation flow are
  unchanged.
- `RecoverResultSheet.show`, bottom-sheet options, and Continue behavior are
  unchanged.
- Result calculations, attention-zone selection, displayed numeric values,
  metric labels, progress note, and disclaimer wording are unchanged.
- Schulte and Stroop call sites are unchanged.
- `FocusZoneBar` continues to use the existing `AttentionBar`; marker direction,
  thresholds, and zone colors are not reimplemented.

## Files

- `lib/features/focus/presentation/screens/focus_sheets.dart`
- `lib/features/focus/presentation/screens/recover_result_screen.dart`
- `lib/features/focus/presentation/screens/recover_result_sheet.dart`
- `lib/features/focus/presentation/widgets/focus_zone_bar.dart` (new)
- `lib/features/focus/presentation/widgets/recover_result_widgets.dart` (new)
- `test/features/focus/recover_result_widgets_test.dart` (new)
- `test/features/focus/recover_sheet_widgets_test.dart`

## Verification status

Static review checked local import/export targets, class declarations, retained
compatibility exports, removal of duplicate result helper methods, and Dart
lexical tokenization. Flutter/Dart SDK was not available in the patching
container, so `dart format`, `flutter analyze`, and Flutter tests must still be
run in the developer's project environment.
