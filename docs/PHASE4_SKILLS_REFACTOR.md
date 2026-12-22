# Phase 4 — Skills Refactor

## Scope

This patch is based on `ascension_phase3_profession_buildfix4.zip`. It intentionally changes only Skills presentation files and the two shared token files needed to move Skills-only design values out of Core.

## What changed

- Extracted SkillPage's private presentation widgets into `skill_page_actions.dart` and `skill_page_progress_widgets.dart`.
- Extracted SkillSessionScreen's metrics/end-action widgets into `skill_session_widgets.dart`.
- Added named `key` parameters to the newly public widgets.
- Moved Skills-only colors into `features/skills/presentation/theme/skills_palette.dart`; values are copied unchanged.
- Moved the Skills-only `sessionRingSize` token into `SkillsSizes`.
- Left color tokens in `AppColors` whenever any non-Skills feature uses them.
- Did not change `SessionService`, FoundationController, ProfessionController, persistence formats, XP calculations, activity keys, route names, or session recovery behavior.

## Architecture observations (not changed in this patch)

- Skills does not own the source-of-truth skill records. FoundationController and ProfessionController remain the owners for their respective skill kinds. SkillPage selects the matching owner by `SkillKindEnum`; introducing a new aggregate controller now would broaden the change unnecessarily.
- SessionService remains in Core because it is registered at app scope and participates in app bootstrap, points, focus/session guards, and recovery flows.
- `SessionRecoveryCoordinator` is mounted by MainShell and owns interrupted-session recovery. It remains a Skills presentation coordinator rather than moving persistence into the UI.
- `LevelUpOverlay` is located under Home but is invoked by Foundation and Skills too. This is a cross-feature placement issue; moving it safely requires removing its direct dependency on InventoryController and passing skin data explicitly. It is recorded for a dedicated shared-overlay refactor, not changed here.
- `skill_session_screen.dart` intentionally retains the lifecycle, Eye Break interruption/recovery and wakelock sequencing. These operations are tightly coupled and were not split into more files during a presentation-only pass.

## Verification performed in the patch workspace

- Confirmed each moved color token had consumers only in `lib/features/skills` (or no longer had a live consumer) before removing the declaration from `AppColors`.
- Confirmed shared color tokens remain in `AppColors`.
- Confirmed all old `AppColors.<movedToken>` references in Skills were replaced with `SkillsPalette.<token>`.
- Confirmed the old `AppSizes.sessionRingSize` reference was replaced with `SkillsSizes.sessionRingSize`.
- Confirmed all extracted imports resolve to files present in the patch or the existing project tree.

Flutter/Dart SDK is not available in the patch environment. Therefore `dart format`, `flutter analyze`, `flutter test`, and Android runtime verification must be run locally before this phase is accepted.

## Apply

Extract this patch ZIP into the project root, preserving folder structure and allowing it to replace only the files included. It does not contain the full project and will not overwrite unrelated files or the separate navigation test fix.
