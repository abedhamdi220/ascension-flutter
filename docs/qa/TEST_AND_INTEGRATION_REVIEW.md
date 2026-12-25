# Test and Integration Test Review

## Scope

Reviewed the uploaded project snapshot:
- 96 Dart files matching `test/**/*_test.dart`.
- 1 end-to-end suite: `integration_test/app_user_journeys_test.dart`.
- The `pubspec.yaml` declaration for the Flutter `integration_test` SDK package.
- Imports used by all 97 Dart test files.

## Applied correction

### Business overdraft journey

`integration_test/app_user_journeys_test.dart` previously entered `2000` into the Purchase amount field and immediately expected the insufficient-budget validation message.

The production `TransactionSheet` uses a `Form` with submit-triggered validation; it does not enable `AutovalidateMode.onUserInteraction`. Therefore, changing the field value alone does not guarantee that the new validation message is evaluated. The previous assertion could observe the old validation state and fail even though the form's submit validation was correct.

The test now performs the same user action that triggers validation:
1. Enter the overdraft amount.
2. Ensure the submit action is visible.
3. Hide the keyboard.
4. Tap `Record Transaction`.
5. Assert the insufficient-budget message and verify that no ledger row was created.

This keeps the test aligned with the actual UI contract and still verifies that an overdraft cannot be persisted.

## Static checks performed on the uploaded snapshot

- All 97 Dart test/integration files were enumerated.
- All `package:life_game/...` imports and relative imports in those files resolve to existing files in the uploaded snapshot: **0 missing imports**.
- The referenced `PrefKeys`, `BoxNames`, `Constants`, and `HiveTypeIds` used in the integration suite resolve to declarations in `lib/core/constants/constants.dart`.
- `integration_test` is declared as an SDK dev-dependency in `pubspec.yaml`.

## Execution limitations

This environment does not contain the Flutter or Dart SDK, so `dart analyze`, `flutter analyze`, `flutter test`, and device integration tests were not executed against this snapshot. The uploaded RAR also omits the Flutter `assets/` directories declared by `pubspec.yaml`; therefore this snapshot is not a complete buildable copy of the application. No execution success is claimed.

Before release, run on the complete Windows project with assets restored:

```powershell
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze
flutter test --coverage --reporter expanded
flutter test integration_test/app_user_journeys_test.dart -d emulator-5554 --reporter expanded
flutter build apk --debug
```

Android Gradle unit tests additionally require a working JDK (`JAVA_HOME`) and access to the configured Android Maven repositories.
