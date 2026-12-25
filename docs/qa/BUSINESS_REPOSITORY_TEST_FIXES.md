# Business repository test fixes

## Observed failures

The latest `flutter test --reporter expanded` log reports two failing tests in
`test/core/data/repositories/business_repositories_test.dart`:

- `ProjectRepository rejects blank IDs and duplicate saves`
- `ProjectTxnRepository rejects blank transaction IDs, blank project IDs, and duplicate IDs`

Both failures originate from repository methods that validate arguments before
returning a `Future`. `ProjectRepository.save`, `ProjectRepository.update`, and
`ProjectTxnRepository.save` are not declared `async`; their validation errors
are therefore thrown synchronously. Passing the invocation result to
`expectLater(..., throws...)` evaluates the invocation before the matcher can
observe it.

## Changes

- Use synchronous `expect(() => repository.method(...), throws...)` for those
  synchronous validation paths.
- Keep `await expectLater(...)` for `delete`, whose `async` implementation
  reports the validation error through its returned Future.
- Keep `await expectLater(...)` for `saveMany`, whose `async` implementation
  reports validation errors through its returned Future.
- Leave the non-blocking `use_super_parameters` style info unchanged. It is not
  a compile error, and the test fake constructor remains explicit to avoid an
  unrelated constructor-signature change.

No production repository behavior was changed.

## Verification still required on the Windows Flutter environment

```powershell
dart format test/core/data/repositories/business_repositories_test.dart test/features/business_controller_test.dart
flutter analyze test integration_test
flutter test test/core/data/repositories/business_repositories_test.dart --reporter expanded
flutter test --reporter expanded
flutter test integration_test/app_user_journeys_test.dart -d emulator-5554 --reporter expanded
```

The pasted run log showed `flutter analyze test integration_test` with one info
and no errors before this patch. It showed two failures in the full unit/widget
test run. It did not include a completed integration-test run.
