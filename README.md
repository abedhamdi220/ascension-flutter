# Ascension

**PLAY · PLAN · ACHIEVE**

Ascension is an offline-first personal growth Flutter app inspired by chess progression. Every skill session, foundation habit, goal, and business action feeds a unified local-first experience designed around deliberate focus and long-term mastery.

---

## Key Features

- **60-Level Chess Progression** — Advance from Level 1 to Level 60 (`1,000 XP` per level) across six chess stages (`Pawn`, `Knight`, `Strategist`, `Fortress`, `Sovereign`, `King`).
- **Skills & Skill Trees** — Train physical **Foundation** skills and career-specific **Profession** skills with quadratic leveling and timed focus sessions.
- **Focus & Attention Economy** — Track your attention bar (`0–100%`), spend focus on deep work, recover via cognitive mini-activities (Stroop / Schulte / Chess), and follow gentle daily decay rules.
- **Eye Rest Reminders** — Time-sensitive eye-break overlays prioritized cleanly through a shared `OverlayQueue`.
- **Plan & Goals** — Break long-term goals into daily tasks, track completion rings, and earn achievement badges.
- **Business Tracker** — Manage projects and financial transactions locally.
- **Profile, Achievements & Statistics** — View streaks, unlocked achievements, character inventory, daily performance reports, and long-term progress.
- **Local-First & Private** — All data is stored on-device with Hive CE and SharedPreferences. No backend or account required.

---

## Tech Stack

| Layer | Technology |
| --- | --- |
| Framework | Flutter (Dart SDK `^3.14.2`, currently targeting Android) |
| State Management | `provider` |
| Local Storage | `hive_ce`, `hive_ce_flutter`, `shared_preferences` |
| UI & Typography | `material_ui`, `flutter_screenutil`, `flutter_svg`, `IBM Plex Sans Arabic`, `Playfair Display` |
| Utilities | `intl`, `wakelock_plus`, `url_launcher`, `smooth_page_indicator` |
| Testing & Tooling | `flutter_test`, `flutter_lints`, `build_runner`, `hive_ce_generator` |

---

## Project Structure

```text
.
├── android/            # Android project & release signing guide (README_RELEASE_SIGNING.md)
├── assets/             # artwork/, covers/, fonts/, inventory/, pieces/, png/, svg/
├── lib/
│   ├── app/            # Bootstrap, DI providers, entry point, navigation shell
│   ├── core/
│   │   ├── assets/     # Centralized asset paths and preloading
│   │   ├── constants/  # Economy config, presets, sizes, strings
│   │   ├── data/       # Hive repositories & local preferences
│   │   ├── domain/     # Pure progression curves & business rules (17 rule modules)
│   │   ├── enums/      # Typed domain enums
│   │   ├── extensions/ # Dart extensions
│   │   ├── mixins/     # Reusable mixins
│   │   ├── models/     # Hive data models & generated adapters
│   │   ├── services/   # Ledger, sessions, attention, migrations, screen time, overlay queue
│   │   ├── theme/      # V11.4 editorial dark & light palettes and typography
│   │   └── widgets/    # Reusable editorial UI components
│   └── features/       # 13 feature modules (business, eye_break, focus, foundation, home,
│                       # onboarding, plan, profession, profile, report, settings, skills, splash)
├── test/               # Unit, widget, and architecture tests (app/, core/, features/)
└── tool/               # Project helper scripts
```

---

## Getting Started

### Prerequisites

- Flutter SDK compatible with Dart `^3.14.2`
- Android Studio / Android SDK (for emulator or physical device builds)

### Run Locally

```bash
# 1. Install dependencies
flutter pub get

# 2. (Only when editing @HiveType models) Regenerate Hive adapters
dart run build_runner build --delete-conflicting-outputs

# 3. Run in debug mode
flutter run
```

### Quality Checks & Tests

```bash
flutter analyze
flutter test
```

### Build a Release APK (Android)

```bash
flutter clean
flutter pub get
flutter build apk --release
```

Output file:
```text
build/app/outputs/flutter-apk/app-release.apk
```

For production signing setup, see `android/README_RELEASE_SIGNING.md`.

---

## Documentation

- [Architecture & Progression Math](docs/ARCHITECTURE.md)
- [Usage Guide](docs/USAGE.md)
- [Android Release Signing](android/README_RELEASE_SIGNING.md)

---

## License

This project is currently maintained as a private/personal repository (`publish_to: 'none'`).
