# Business Screen test diagnostic patch

This patch changes only `test/features/business/business_screen_test.dart`.
It adds stage markers around `BusinessController.createProject`, `pumpWidget`, and
`pumpAndSettle`, and bounds the relevant waits so a stalled stage is reported
instead of leaving the test running for several minutes.

It does not change application or production code. It is diagnostic only and
should be removed/reverted after the cause is identified.

Run:

```powershell
dart format test/features/business/business_screen_test.dart
flutter test test/features/business/business_screen_test.dart --plain-name "renders project summary and project card after data loads" --reporter expanded
```

The last `BUSINESS_DIAG` marker identifies the operation that did not complete.
