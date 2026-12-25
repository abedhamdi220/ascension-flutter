# Ascension

<p align="center">
  <strong>PLAY · PLAN · ACHIEVE</strong><br />
  A chess-inspired, offline-first personal growth app built with Flutter.
</p>

<p align="center">
  <img src="docs/assets/screenshots/overview/ascension-overview.jpg" alt="Ascension app overview featuring the Home, Foundation, Profession, and Business screens" width="100%" />
</p>

<p align="center">
  <em>Real application screenshots, arranged into a single visual overview. Personal profile values are blurred in the public documentation copies.</em>
</p>

Ascension turns deliberate practice into a visible progression journey. It brings skill development, attention management, goals, and a lightweight business tracker into one local-first mobile experience. Character progression is presented through chess-inspired stages, from Pawn to King.

> **Project scope:** The repository currently describes an Android-focused Flutter application. App data is stored on the device; the project does not require a backend account for the documented core experience.

## At a glance

- **Character progression:** 60 character levels, with 1,000 XP per level and six chess-inspired stages.
- **Foundation skills:** Track physical-development areas such as Muscles, Tendons, Heart, Cardio, and Flexibility.
- **Profession skills:** Choose a professional path and build career-specific characteristics and skill trees.
- **Focus management:** Spend attention on focused work and recover it through cognitive activities or chess.
- **Goals:** Organize long-term goals and their daily tasks in the Plan area.
- **Business tracking:** Keep local project and income/expense records.
- **Progress review:** Review the character state, streaks, achievements, statistics, and daily reports.
- **Eye-break reminders:** Time-sensitive reminders are coordinated through a shared overlay queue.
- **Local-first storage:** Hive CE and SharedPreferences keep the documented app data on-device.

## Explore the interface

The overview above highlights four representative areas of the app. The full catalogue contains all twelve supplied captures, including onboarding, Plan, Spend Focus, Recover Focus, and the branded splash screen.

- [Open the complete screenshot catalogue](docs/SCREENSHOTS.md)
- [Read the step-by-step usage guide](docs/USAGE.md)

Screenshots are visual references from a running app. XP, focus values, selected activities, project totals, and other visible progress values are examples from the captured state, not guaranteed defaults for a new installation.

## How the progression works

### Character progression

The character progression curve is defined for 60 levels. Each character level requires 1,000 XP. The six ten-level stages are:

| Character levels | Stage |
|---:|---|
| 1–10 | Pawn |
| 11–20 | Knight |
| 21–30 | Strategist |
| 31–40 | Fortress |
| 41–50 | Sovereign |
| 51–60 | King |

### Skill progression

Skill levels use a quadratic XP curve. The amount required to advance grows with the current level: the first level-up requires 100 XP, the next requires 200 XP, then 300 XP, and so on. The formula and examples are documented in [Architecture & Progression](docs/ARCHITECTURE.md).

### Focus and recovery

Attention is represented on a 0–100 scale. The current rules define a 10-point recovery for five minutes of a Schulte Table or Stroop activity, and a 10-point recovery for ten minutes of chess play or training. At 06:00 local time, the daily decay subtracts 20 points from this scale (a fixed-point deduction, not a relative 20% multiplier). Spend Focus applies the selected activity's configured attention cost; review the on-screen preview before starting a session. Focus actions and Plan task completion do not award XP by themselves; XP comes from active skill-development sessions.

## Technology

| Area | Technology |
|---|---|
| Framework / language | Flutter and Dart (Dart SDK constraint: `^3.14.2`) |
| State management | Provider |
| Local persistence | Hive CE, `hive_ce_flutter`, SharedPreferences |
| UI and assets | `material_ui`, `flutter_screenutil`, `flutter_svg`; IBM Plex Sans Arabic and Playfair Display fonts |
| Utilities | `intl`, `wakelock_plus`, `url_launcher`, `smooth_page_indicator` |
| Tests and code generation | `flutter_test`, `integration_test`, `flutter_lints`, `build_runner`, `hive_ce_generator` |

The dependency constraints in `pubspec.yaml` are the source of truth. Do not infer that every package is at its latest published version from this overview.

## Getting started (development)

### Requirements

- Flutter SDK compatible with the Dart constraint in `pubspec.yaml` (`^3.14.2`).
- Android Studio and an Android SDK for Android emulator or device builds.

### Run the application

```bash
flutter pub get
flutter run
```

When Hive model definitions or generated adapters change, regenerate the adapters with:

```bash
dart run build_runner build --delete-conflicting-outputs
```

### Validate changes

```bash
flutter analyze
flutter test
```

The repository also contains device-dependent integration tests. List connected targets, then run the relevant test file on a connected Android device or emulator. Replace the placeholders with the actual file name and device ID:

```bash
flutter devices
flutter test integration_test/<test_file>.dart -d <device-id>
```

### Build signed Android artifacts

First configure the upload keystore and `android/key.properties` as described in [Android Release Signing](android/README_RELEASE_SIGNING.md). The repository intentionally fails a normal Release build when the signing configuration is absent.

For a signed APK:

```bash
flutter build apk --release
```

Output: `build/app/outputs/flutter-apk/app-release.apk`.

For a Google Play App Bundle (the preferred Play Store format):

```bash
flutter build appbundle --release
```

Output: `build/app/outputs/bundle/release/app.aab`.

The Android signing guide also documents a debug-signed Release-mode preview for local testing only. Never distribute or upload that preview as a production artifact.

## Repository layout

```text
.
├── android/                 # Android project and release-signing guide
├── assets/                  # App artwork, covers, fonts, inventory, pieces, SVG and PNG assets
├── docs/                    # Usage, architecture and screenshot documentation
├── lib/
│   ├── app/                 # App bootstrap, dependency wiring and navigation
│   ├── core/                # Shared data, domain rules, services, models and design system
│   └── features/            # Feature-first presentation and application modules
├── test/                    # Unit, widget and architecture tests
├── integration_test/        # Device-dependent integration tests
└── tool/                    # Project helper scripts
```

## Documentation

- [Documentation index](docs/README.md)
- [Usage Guide](docs/USAGE.md)
- [Architecture & Progression](docs/ARCHITECTURE.md)
- [Screenshot Catalogue](docs/SCREENSHOTS.md)
- [Android Release Signing](android/README_RELEASE_SIGNING.md)

## Data and privacy considerations

Ascension is documented as an offline-first application. Its core progress data is stored locally using Hive CE and SharedPreferences; the repository's current overview does not describe a cloud-sync or account-backed recovery service. Uninstalling the app or clearing its application storage can remove locally stored data. Keep a separate backup where the platform or your own release process provides one; do not assume that reinstalling restores progress.

## License

No open-source license is declared in the repository at the time this README was prepared. The `publish_to: 'none'` setting in `pubspec.yaml` prevents accidental publication to pub.dev; it is not itself an open-source license. Add a `LICENSE` file before inviting external reuse under explicit terms.
