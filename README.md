# Ascension quality follow-up

This package prepares a small, reviewable follow-up for the repository:

1. Correct the attention unit wording in `docs/ARCHITECTURE.md` from percentages to fixed points, matching the arithmetic in `AttentionService`.
2. Correct three stale comments in `attention_service.dart` and `economy_config.dart`. These are comment-only changes; no application behavior changes.
3. Remove `docs/assets/screenshots/overview/ascension-overview.webp` only if no text file references it. The README and screenshot catalogue use `ascension-overview.jpg`.
4. Add a GitHub Actions workflow that runs `flutter pub get`, `flutter analyze`, and `flutter test` on pushes and pull requests to `main`.

## Apply on Windows PowerShell

1. Extract this package somewhere outside the repository.
2. Open PowerShell in the root of `ascension-flutter` (the folder containing `pubspec.yaml` and `.git`).
3. Preview the changes first:

   ```powershell
   & "C:\path\to\apply-ascension-quality-followup.ps1" -WhatIf
   ```

4. Apply after reviewing the preview:

   ```powershell
   & "C:\path\to\apply-ascension-quality-followup.ps1"
   ```

The script creates backups in `%TEMP%`, refuses to overwrite an existing CI workflow, and refuses to delete the duplicate image if a text file references it.

## Review and validate

```powershell
git status --short
git diff --check
git diff
flutter pub get
flutter analyze
flutter test --reporter expanded
```

Do not commit until the local checks finish successfully. Integration tests remain device-dependent and are not included in this CI workflow.

## Suggested separate commits

```powershell
git add docs/ARCHITECTURE.md lib/core/services/attention_service.dart lib/core/constants/economy_config.dart docs/assets/screenshots/overview/ascension-overview.webp
git commit -m "docs: clarify attention units and remove duplicate overview"

git add .github/workflows/flutter-ci.yml
git commit -m "ci: add Flutter analyze and test workflow"
```

If the duplicate image is already absent, `git add` may report that path as missing; simply omit that path from the command.
