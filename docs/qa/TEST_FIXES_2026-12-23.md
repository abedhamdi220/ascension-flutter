# Test and integration test fixes — 2026-12-23

## Fixed analyzer errors

- Replaced every `await tester.testTextInput.hide()` with the synchronous `tester.testTextInput.hide()` call in the integration journey and Business widget tests. The following `await tester.pump()` remains in place to process the resulting frame and preserve interaction ordering.
- Changed `_pumpUntil` to call `pumpAndSettle` with its supported optional positional arguments: frame duration, engine phase, and timeout. The former `timeout:` named argument was not part of the API signature.
- Replaced deprecated `package:flutter/material.dart` imports in the integration journey and semantic color test with the project's `package:material_ui/material_ui.dart` facade.

## Additional lint cleanup

- Converted the local async callback in `eye_break_notification_restore_test.dart` into a local function declaration.
- Removed imports reported as unnecessary in the three Focus widget tests.

## Intentionally unchanged

- The `prefer_super_parameters` suggestion in `business_controller_test.dart` is non-blocking. The base `ProjectRepository` exposes a private field-formal parameter; the existing explicit forwarding constructor is retained to avoid changing production API solely for a lint suggestion.
- Spell-checker suggestions for `Schulte` and `autovalidate` are vocabulary warnings, not Dart analyzer diagnostics. These are valid domain/API terms and were not renamed.

## Verification status

Static edits were cross-checked against the analyzer diagnostics supplied with the project. This environment does not contain the Dart or Flutter SDK, so `dart format`, `flutter analyze`, `flutter test`, and the device integration test could not be executed here. Re-run those commands on the Windows development machine before accepting the patch.
