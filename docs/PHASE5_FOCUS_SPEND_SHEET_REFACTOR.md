# Phase 5 — Focus: Spend Sheet UI Extraction

## Scope

This slice moves the Spend sheet's display-only sections from `SpendSheet` into
`presentation/widgets/spend_sheet_widgets.dart`:

- `SpendActivitySelector` renders the activity chips and empty state. Selection,
  add, and delete actions are callbacks owned by `SpendSheet`.
- `SpendDurationSelector` renders the preset/custom duration controls. The
  `TextEditingController` and selected-duration state remain owned by
  `SpendSheet`.
- `SpendAttentionSummary` renders the attention preview inside the existing
  `FocusPanel`. All attention-loss calculations remain in `SpendSheet`.
- `SpendSectionLabel`, the activity/duration chip, its dashed-border painter,
  and the attention value text are local presentation helpers.

## Deliberately unchanged

- Activity selection fallback (`_findActivity`).
- Add-activity modal configuration and post-add selection behavior.
- Delete confirmation, archive call, selected-item clearing, and error feedback.
- Duration presets (10, 20, 30, 60), custom default (45), and validation range
  (1–1440 minutes).
- Attention-loss formula, clamping bounds, floor behavior, and displayed label.
- `FocusController.startSpend`, duplicate-start guard, loading state, and route
  pop behavior.
- SettingsController ownership of activity archival.
- Theme colors, border dimensions, spacing, typography, and LTR numeric preview.

No controller, service, repository, persistence key, session rule, timer, or
navigation behavior was changed.

## Tests added

`test/features/focus/spend_sheet_widgets_test.dart` covers:

- Activity labels and selection/delete/add callback delegation.
- Empty activity state and add-action visibility.
- Deleting activity progress indicator.
- Duration preset/custom interaction and controller updates.
- Attention summary values and formula text.

## Verification requirement

The editing environment did not contain Flutter/Dart executables. Run the
following from the project root before accepting this patch:

```powershell
dart format lib/features/focus/presentation/screens/spend_sheet.dart lib/features/focus/presentation/widgets/spend_sheet_widgets.dart test/features/focus/spend_sheet_widgets_test.dart
flutter analyze
flutter test test/features/focus/spend_sheet_widgets_test.dart
flutter test test/features/focus/active_spend_session_test.dart
flutter test test/features/focus/focus_controller_spend_test.dart
flutter test
```
