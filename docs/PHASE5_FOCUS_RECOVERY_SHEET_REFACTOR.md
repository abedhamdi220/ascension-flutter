# Ascension — Phase 5: Recovery Sheet UI Refactor

This is an incremental patch for the existing Phase 5 project. Extract only the
listed files into the project root; it is not a full project archive.

## Scope

- Move the reusable `FocusPanel` presentation primitive from the screen-oriented
  `focus_sheets.dart` file to `presentation/widgets/focus_panel.dart`.
- Re-export `FocusPanel` from `focus_sheets.dart` so all existing imports remain
  source-compatible during this migration.
- Extract the Recovery sheet's active chess banner, progress row, and option tile
  into `presentation/widgets/recover_sheet_widgets.dart`.
- Keep session ownership, timer scheduling, clock reads, chess start/finish/
  discard operations, URL launching, navigation, and error handling in
  `RecoverSheet`.
- Add focused widget tests for the extracted components and the compatibility
  export.

## Behavior intentionally preserved

- `RecoverSheet` still owns and cancels the one-second chess ticker.
- The ticker still calls `setState` only while a chess session is active.
- Elapsed time is still computed from `ActiveChessSession.elapsedSeconds` using
  the app's `GuardedClock`; the computed integer is passed into the extracted
  banner as presentation data.
- Chess session creation, external URL launching, failure rollback, finish,
  discard, and result navigation are unchanged.
- Progress ratio clamping, displayed MM:SS values, tile text, icons, spacing,
  colors, and callbacks are preserved.
- Existing imports of `FocusPanel` from `screens/focus_sheets.dart` continue to
  work through an export bridge.

## Files

- `lib/features/focus/presentation/screens/focus_sheets.dart`
- `lib/features/focus/presentation/screens/recover_sheet.dart`
- `lib/features/focus/presentation/widgets/focus_panel.dart` (new)
- `lib/features/focus/presentation/widgets/recover_sheet_widgets.dart` (new)
- `test/features/focus/recover_sheet_widgets_test.dart` (new)
- `docs/PHASE5_FOCUS_RECOVERY_SHEET_REFACTOR.md` (new)

## Local verification

Run from the project root:

```powershell
dart format `
  lib/features/focus/presentation/screens/focus_sheets.dart `
  lib/features/focus/presentation/screens/recover_sheet.dart `
  lib/features/focus/presentation/widgets/focus_panel.dart `
  lib/features/focus/presentation/widgets/recover_sheet_widgets.dart `
  test/features/focus/recover_sheet_widgets_test.dart

flutter analyze
flutter test test/features/focus/recover_sheet_widgets_test.dart
flutter test test/features/focus/recover_game_timer_test.dart
flutter test test/features/focus/active_spend_session_test.dart
flutter test
```

Flutter/Dart execution is not available in the patch-authoring environment. The
checks performed here are static only; do not treat the analyzer or test suite
as passed until the commands above complete locally.
