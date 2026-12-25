# Ascension public-repository review — 2026-12-25

## Verified from the public `main` branch

- Root `README.md` contains the Ascension overview image (`docs/assets/screenshots/overview/ascension-overview.jpg`) and links to the Usage, Architecture, Screenshot Catalogue, Documentation Index, and Android Release Signing guides.
- `docs/SCREENSHOTS.md` catalogues twelve app captures. All twelve referenced WebP image URLs were opened successfully during this review.
- The public Home and onboarding-profile images have the visible personal name/date values blurred.
- The visual overview is based on the app captures. Both `ascension-overview.jpg` and `ascension-overview.webp` exist and display the same composition; the README and screenshot catalogue reference the JPG.
- `docs/USAGE.md` correctly describes daily attention decay as a fixed 20-point reduction and records the first-run checkpoint behavior.
- `docs/ARCHITECTURE.md` still uses percentage notation for attention values, which conflicts with the point-based implementation and the Usage Guide.
- `AttentionService.applyDailyDecayIfDue()` sends `-EconomyConfig.dailyAttentionDecayAmount`; the configured amount is `20`, and the progress update adds this delta to the current attention value. This is a fixed-point deduction on the 0–100 scale.
- Comments in `AttentionService` and `EconomyConfig` also still say `-20%` / `+10%`; the follow-up script changes comments only, not executable statements.
- The repository's GitHub Actions page currently presents the getting-started screen rather than any workflow runs. The follow-up adds a basic analyze-and-test workflow, pinned to Flutter 3.50.2 to match the developer toolchain previously reported for this project.

## Open technical question — do not change automatically

`EconomyConfig.maxRecoveryGamesPerDay` is `5`, while `AttentionService.recoverGamesRemaining` currently returns `999999` and the service comment says recovery games are unlimited. This may be a deliberately removed limit with a stale constant, or an unfinished enforcement rule. Confirm the intended product behavior before deleting the constant or reintroducing a limit. Search the local source and tests with:

```powershell
rg -n "maxRecoveryGamesPerDay|recoverGamesRemaining|RecoveryLimitReachedException" lib test
```

## Validation boundary

This review inspected public source files and opened each screenshot URL. It did not clone or execute the repository. The review environment could not resolve GitHub for `git clone`, and it has not run `flutter analyze`, `flutter test`, Android builds, or device integration tests. The CI workflow is a proposed quality gate; its first run must be checked before treating it as passing.

## Recommended order

1. Apply the script in preview mode (`-WhatIf`), inspect the plan, then apply.
2. Review `git diff` and confirm only comment/documentation changes, one unused duplicate-image deletion, and one workflow addition are present.
3. Run `flutter pub get`, `flutter analyze`, and `flutter test --reporter expanded` locally.
4. Commit the documentation cleanup and CI workflow separately.
5. Confirm the first GitHub Actions run succeeds. Run device-dependent integration tests separately on a connected Android target.
