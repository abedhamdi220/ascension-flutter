# Phase 1 — App Shell & Entry Flow

## Scope

This pass reviews the startup/bootstrap sequence, entry routing, Splash, Onboarding, the main navigation shell, and the nested-route observer. The intent is to reduce UI/state concentration while preserving the current startup contract and navigation behavior.

## Existing startup contract retained

1. `main()` ensures Flutter bindings and starts `_BootstrapRoot`.
2. `_BootstrapRoot` displays the branded Splash while `AppBootstrap.initialize()` prepares local storage, preferences, migrations, seed data, services, and the theme controller.
3. The startup path keeps the minimum Splash duration even when initialization finishes early.
4. On successful initialization, `LifeGameApp` installs app providers and `AppEntry` selects Splash, Onboarding, or MainShell based on the saved onboarding flag and profile validity.
5. Initialization failure displays `StartupFailureScreen`; retry remains available.
6. MainShell retains its nested Navigator, cached tab pages, swipe behavior, session recovery, report presentation, Android widget actions, and Eye Break lifecycle hooks.

The two `MaterialApp`/`ScreenUtilInit` configurations in `main.dart` and `life_game_app.dart` remain intentionally separate for now: one is the pre-dependency bootstrap shell and one is the fully initialized application. Merging them would change the lifecycle boundary and is deferred until a dedicated integration test can cover success, failure, retry, and theme changes.

## Changes in this pass

### 1. Extracted the Shell navigation bar

Moved the navigation bar widget from `main_shell.dart` into:

`lib/app/navigation/widgets/shell_navigation_bar.dart`

The following behavior and presentation were retained:

- Five destinations and their current labels/icons.
- Light/dark colors.
- Responsive dimensions and text scaling.
- Maximum content width.
- Safe-area handling.
- Selected-state semantics.
- Tap callback index.

`MainShell` still owns tab selection, PageController animation, nested-route handling, and page caching. The extracted widget is presentational and receives `selectedIndex` and `onDestinationSelected` from its owner.

### 2. Extracted Onboarding theme composition

Moved the palette selector and theme construction into:

`lib/features/onboarding/presentation/theme/onboarding_theme.dart`

The screen retains its per-state theme cache because it depends on the current base ThemeData, selected palette, and ScreenUtil scale factor. No palette values, gradients, typography, input styles, or date-picker styles were changed.

### 3. Removed duplicate AppEntry destination resolution

`_handleSplashReady` and `_enterMain` now delegate to `_resolveDestinationFromSavedState()`. The helper reads the current profile and onboarding preference once, computes the same `canEnterMain` decision, and updates the destination/replay state.

The pure `AppEntryPolicy` rules remain unchanged.

### 4. Removed remaining Arabic source comments

Translated the remaining Arabic code comments and documentation comments to English in seven Dart files. This changed comments only; no identifiers, persisted preference keys, model fields, values, or runtime logic were changed.

### 5. Added focused tests

- `test/app/navigation/shell_navigation_bar_test.dart`
  - Verifies all five destinations are rendered.
  - Verifies a destination tap reports the matching index.
  - Verifies no destination is marked selected while a subroute is active.
- `test/features/onboarding/onboarding_theme_test.dart`
  - Verifies light/dark palette selection.
  - Verifies key theme values remain sourced from the supplied palette.
- `test/features/splash/splash_screen_test.dart`
  - Verifies `onReady` fires after the configured delay.
  - Verifies disposal cancels the delayed callback.

Existing tests for `AppEntryPolicy` and `MainShellRouteObserver` remain in place.

## Deliberately not changed

- `main.dart` bootstrap ownership and retry flow.
- `AppBootstrap` initialization order and repository/service construction.
- `AppProviders` registrations and lazy/eager creation choices.
- `LifeGameApp` theme listening, providers, LTR root, and backdrop.
- `AppEntryPolicy` rules and persisted onboarding/profile data.
- `MainShell` session recovery, timers, notifications, widget actions, report flow, tab order, and tab cache.
- Splash artwork, duration, animation, status-bar styling, and loading copy.
- Onboarding page order, validation, skip rules, profile persistence, and replay behavior.

These are intentionally left stable because they coordinate asynchronous startup, persistent state, platform integrations, or nested navigation. They should only be changed in a later focused pass with integration coverage.

## Static checks performed in the editing environment

- All `package:life_game/` and relative Dart imports in `lib/` and `test/` resolve to existing files.
- The old private `_ShellNavigationBar` symbol has no remaining references.
- The prior private onboarding theme helper names have no remaining references.
- All three new test files and both extracted feature/widget files are present.
- The Phase 0 English-only cleanup remains present in this package.
- A repository text/source scan found no Arabic characters in the scanned text files.

## Required local verification

The editing environment did not have the Flutter or Dart SDK, so the test suite and analyzer were not run here. From the project root on the development machine, run:

```bash
dart format lib test
dart format --set-exit-if-changed lib test
flutter analyze
flutter test test/app/app_entry_policy_test.dart
flutter test test/app/main_shell_route_observer_test.dart
flutter test test/app/navigation/shell_navigation_bar_test.dart
flutter test test/features/onboarding/onboarding_theme_test.dart
flutter test test/features/splash/splash_screen_test.dart
flutter test
flutter run
```

Do not start Phase 2 until analyzer errors, test failures, and startup/navigation regressions are resolved.
