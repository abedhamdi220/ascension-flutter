#!/usr/bin/env bash
set -euo pipefail

# Run from the Flutter project root after restoring platform and asset folders.
if ! command -v flutter >/dev/null 2>&1 || ! command -v dart >/dev/null 2>&1; then
  echo "Flutter and Dart SDKs are required." >&2
  exit 2
fi

flutter pub get
dart format lib test tool
flutter gen-l10n
flutter pub run build_runner build --delete-conflicting-outputs
flutter pub run tool/check_architecture.dart
flutter analyze
flutter test
flutter build apk --release
