# Phase 3 — Profession Refactor

## Scope

This phase reorganizes the Profession feature without changing its product rules, preset data, persistence schema, public controller API, or existing navigation destinations.

## Structural changes

```text
lib/features/profession/
├── application/
│   └── services/
│       └── profession_preset_tree_service.dart
├── domain/
│   └── profession_presets.dart
└── presentation/
    ├── controllers/
    │   └── profession_controller.dart
    ├── screens/
    │   ├── profession_picker_screen.dart
    │   ├── profession_screen.dart
    │   └── skill_tree_screen.dart
    ├── theme/
    │   ├── profession_palette.dart
    │   └── profession_screen_colors.dart
    └── widgets/
        ├── profession_picker_widgets.dart
        ├── profession_overview_hero.dart
        ├── profession_characteristic_card.dart
        ├── profession_skill_widgets.dart
        └── skill_tree_widgets.dart
```

### Preset catalog

`ProfessionPresets` and its immutable preset model types moved from `core/constants/profession_presets.dart` to `features/profession/domain/profession_presets.dart`. The catalog contents were moved byte-for-byte; preset keys and names were not changed.

### Preset tree application service

The `_ensurePresetTree` and `_ensurePresetSkill` implementation moved from `ProfessionController` to `ProfessionPresetTreeService`.

The service preserves the original behavior for:

- rejecting a different already-selected preset;
- returning a completed tree without rebuilding it;
- recovering partially persisted characteristics and skills;
- reusing renamed records by their structural slot;
- persisting the completion marker only after the full tree is saved.

`ProfessionController` still serializes the same operations and delegates to the service. The service reads the current persisted Profession from `ProfessionRepository` inside the serialized operation, matching the original lookup timing. The controller public API is unchanged. The existing deletion/session protection and rollback methods remain in the controller.

### Presentation

The three large screens now compose smaller, feature-owned widgets. Picker selection and custom-profession callbacks remain in the screen state; presentation widgets receive callbacks rather than reaching into that state.

The Profession overview and characteristic-only color tokens moved to `ProfessionScreenColors`. Twenty-six color declarations were moved with their original initializer expressions unchanged. Shared Profession skill colors and Skill Tree colors remain in `AppColors` because other features still consume them.

### Shared rules intentionally retained in Core

`CharacteristicRules` and `SkillTreeRules` are shared domain rules used outside Profession. They remain in Core. No other feature should import `ProfessionScreenColors`, `ProfessionPalette`, or Profession presentation widgets for shared UI or color values.

## Tests and verification

Added `test/features/profession/profession_presets_test.dart` to check preset count, uniqueness of all preset keys, the expected characteristic/root-skill counts, and tree-node counts.

The existing `test/features/skill_tree_controllers_test.dart` remains the regression coverage for preset creation/recovery, rename behavior, tree operations, and guarded deletion/rollback.

Static checks performed while preparing this archive:

- all changed Dart files passed delimiter/string/comment balance checks;
- all local `package:life_game/` and relative imports resolve to files;
- no references remain to the old Core preset path;
- preset catalog contents match the previous file byte-for-byte;
- all 26 moved color initializer expressions match the original values;
- no missing `AppColors` or `ProfessionScreenColors` token references were found;
- the English-only and localization checks remain in place.

Flutter/Dart SDK was not available in the editing environment. Therefore `dart format`, `flutter analyze`, `flutter test`, and an Android build have **not** been run and are not claimed as passing. Run the commands below on the development machine before accepting Phase 3.

```bash
dart format lib/features/profession test/features/profession test/features/skill_tree_controllers_test.dart
flutter analyze
flutter test test/features/profession/profession_presets_test.dart
flutter test test/features/skill_tree_controllers_test.dart
flutter test
flutter run
```
