# Phase 2 — Foundation Feature Refactor

## Scope

This pass reorganizes the Foundation presentation layer and moves Foundation-only presentation colors out of the global palette. The goal is to make the screen easier to maintain while leaving skill progression, persistence, XP awards, session protection, and existing navigation behavior unchanged.

## Resulting feature structure

```text
lib/features/foundation/
├── presentation/
│   ├── controllers/
│   │   └── foundation_controller.dart
│   ├── screens/
│   │   └── foundation_screen.dart
│   ├── theme/
│   │   └── foundation_palette.dart
│   └── widgets/
│       ├── add_foundation_skill_card.dart
│       ├── add_subskill_sheet.dart
│       ├── foundation_header.dart
│       ├── foundation_skill_card.dart
│       └── foundation_summary_card.dart
```

## Changes

### 1. Reduced screen orchestration responsibility

`foundation_screen.dart` went from 1,153 lines to approximately 209 lines. It now coordinates the screen layout, reads Foundation state, computes the existing overview totals, and handles the top-level add-point flow.

### 2. Extracted presentation components

- `foundation_header.dart` owns the introductory copy and editorial hero banner.
- `foundation_summary_card.dart` owns the overall level/progress summary and its decorative marks.
- `foundation_skill_card.dart` owns a skill row and its +1 point control.
- `add_subskill_sheet.dart` owns the stateful add-subskill form and save feedback.
- `add_foundation_skill_card.dart` owns the dashed add-skill affordance and painter.

The extracted public widgets accept keys. The summary mark and dashed border painter remain private implementation details within their owning files.

### 3. Moved Foundation-only colors to a feature palette

Created `features/foundation/presentation/theme/foundation_palette.dart` and moved 52 color declarations that are only used by Foundation presentation.

The color values were compared with the Phase 1 source and preserved exactly. Shared tokens remain in `AppColors` where other features still use them, including the Foundation banner colors, shared metadata colors, the dark add-card background, the dark icon accent used by Settings, and light progress colors used by Profile statistics.

`AppColors` decreased from 723 lines in the Phase 1 package to 664 lines in this package.

### 4. Kept the Foundation controller stable

`FoundationController` was not modified. Its existing responsibilities remain unchanged:

- Observe skill and points repository changes.
- Serialize Foundation mutations.
- Expose root skills and direct children.
- Award a direct +1 skill/character XP point.
- Add and rename custom subskills.
- Add case-insensitively unique custom activities.
- Prevent fixed-root rename/deletion.
- Prevent deletion while a branch is in an active session.
- Restore a deleted branch if a batch deletion fails after persistence.

`FoundationSkills` also remains in Core because seed/session logic and multiple other features consume the same stable preset catalog. Moving that catalog into a presentation feature would create an undesirable Core-to-Feature dependency.
`FoundationController` is also consumed by Skills presentation/session-recovery code. Its location and public methods were kept stable in this pass; the Skills phase should reassess whether a narrower shared skill-tree application contract is warranted, rather than moving Foundation logic prematurely into Core.

### 5. Preserved overview calculation

The overview still aggregates the fixed Foundation roots and their direct Foundation children. It averages each displayed skill's level and progress using the existing `SkillCurve` rules. XP totals are read once per displayed skill and reused for both aggregates.

### 6. Added tests

`test/features/skill_tree_controllers_test.dart` now additionally covers:

- Only direct Foundation children with a matching characteristic are returned.
- A manual Foundation point adds one skill XP entry.
- Subskill names are trimmed and custom activities are unique without case sensitivity.
- Fixed Foundation roots cannot be renamed or deleted.

`test/features/foundation/foundation_summary_card_test.dart` covers progress clamping above 100% and non-finite progress falling back to zero.

The existing active-session deletion and rollback tests remain in place.

## Deliberately not changed

- `FoundationController` implementation and dependency injection.
- Hive models, type IDs, repository schema, and stored values.
- `FoundationSkills` identifiers, preset keys, activity keys, and seeded data.
- XP formulas, `PointsService`, ledger idempotency, and level-up flow.
- Active-session deletion protection and rollback behavior.
- Foundation screen copy, imagery, card styling, dimensions, gradients, and light/dark visual values.
- Shared colors still used outside Foundation.

## Follow-up observation — root selection in Add Subskill

`AddSubskillSheet` accepts the root list and an optional `initialRootId`, but the current sheet UI does not render a root selector. When opened without an explicit root ID, it defaults to the first root. This behavior was not changed during the refactor to avoid introducing an unrequested UX change. Confirm whether the sheet should expose a root picker in a later UI pass.

## Static checks performed in the editing environment

- All 1,131 local `package:life_game/` imports in `lib/` resolve to existing files.
- All 414 referenced `AppColors` fields resolve to declarations.
- All 52 referenced `FoundationPalette` fields resolve to declarations.
- The 52 moved color values match the Phase 1 source values exactly.
- No literal palette colors were found outside Core or feature presentation/theme files.
- No Arabic characters were found in Dart source files.
- `FoundationController` is byte-for-byte unchanged from Phase 1.

These checks are static source checks, not a substitute for Dart analysis or Flutter execution.

## Required local verification

The editing environment did not contain the Flutter or Dart SDK. Run these commands from the project root before accepting this phase:

```bash
dart format lib/features/foundation test/features/foundation test/features/skill_tree_controllers_test.dart
flutter analyze
flutter test test/features/foundation/foundation_summary_card_test.dart
flutter test test/features/skill_tree_controllers_test.dart
flutter test
flutter run
```

Do not start the next feature until analyzer failures, test failures, or visual regressions in both light and dark themes have been resolved.
