# Phase 5 — Schulte UI Refactor

## Scope

This step extracts only presentation widgets from `SchulteScreen`:

- `SchulteGameAppBar`: timer title slot, back action, and grid-size menu.
- `SchulteBoard`: responsive table cells and number-tap presentation.

`SchulteScreen` remains responsible for timer formatting, lifecycle observation,
round completion, recovery outcome navigation, replay, and personal-best storage.

## Behavior preserved

- Available grid sizes remain 5 through 10.
- Light and dark menu, board, border, timer, and number colors are passed from the
  screen exactly as before.
- Board sizing, cell sizing, font sizing, cell padding, table borders, and LTR
  number presentation remain unchanged.
- A cell tap still calls `SchulteController.selectNumber`; completion still
  starts the existing `_finishGame` flow.
- Board input remains disabled while the app is backgrounded, while the game is
  finishing, or while the completion flow is active.
- No controller, timer, scoring rule, preference, route, or persistence code
  was changed.

## Files

- `lib/features/focus/presentation/screens/schulte_screen.dart`
- `lib/features/focus/presentation/widgets/schulte_game_widgets.dart`
- `test/features/focus/schulte_game_widgets_test.dart`

## Verification

Run on the project machine:

```powershell
dart format `
  lib/features/focus/presentation/screens/schulte_screen.dart `
  lib/features/focus/presentation/widgets/schulte_game_widgets.dart `
  test/features/focus/schulte_game_widgets_test.dart

flutter analyze
flutter test test/features/focus/schulte_game_widgets_test.dart
flutter test test/features/focus
flutter test
```

The source package was checked for changed-file lexical errors and for retention
of the Schulte lifecycle, personal-best, theme-color, and selection wiring.
Flutter analysis and tests must still be run against the local Flutter SDK.
