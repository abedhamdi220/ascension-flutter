# Phase 5 — Focus: Spend Session UI Extraction

## Scope

This slice extracts only the visual widgets at the bottom of `SpendSessionScreen`:

- `SpendAttentionBar`
- `SpendTimerRing`
- `SpendEstimatedLoss`
- private `SpendRingPainter`, `SpendAttentionSegment`, and duration formatter

The screen imports them from `presentation/widgets/spend_session_widgets.dart`.

## Deliberately unchanged

The following remain in `SpendSessionScreen` because they own the Spend session lifecycle and state machine:

- periodic timer and elapsed-time refresh
- target pause, retry, and resume decisions
- Eye Break integration and `ScreenTimeScope` activity
- app lifecycle observer and Wakelock handling
- session completion, persistence, and navigation
- guards preventing duplicate completion

No controller, repository, storage key, session rule, timeout, or target threshold was changed.

## Verification added

`test/features/focus/spend_session_widgets_test.dart` covers remaining-time display, overtime display, live notifier updates, estimated-loss recalculation, and attention-bar construction under the app theme.

## Environment limitation

The editing environment does not contain Flutter or Dart executables. Run `dart format`, `flutter analyze`, the focused widget test, and the existing Focus tests locally before accepting this slice.
