import 'package:flutter_test/flutter_test.dart';
import 'package:life_game/core/constants/foundation_skills.dart';
import 'package:life_game/core/constants/profession_presets.dart';

void main() {
  test('Foundation seed catalog defines the five fixed roots exactly once', () {
    expect(FoundationSkills.all, hasLength(5));
    expect(
      FoundationSkills.all.map((item) => item.systemKey).toSet(),
      hasLength(5),
    );
    expect(
      FoundationSkills.all.map((item) => item.systemKey),
      containsAll(['muscles', 'tendons', 'heart', 'cardio', 'flexibility']),
    );
    for (final root in FoundationSkills.all) {
      expect(root.activities, isNotEmpty);
      expect(
        root.activities.map((item) => item.presetKey).toSet(),
        hasLength(root.activities.length),
      );
    }
  });

  test(
    'each profession preset has two characteristics and five root skills',
    () {
      expect(ProfessionPresets.all, hasLength(6));
      expect(
        ProfessionPresets.all.map((item) => item.presetKey).toSet(),
        hasLength(ProfessionPresets.all.length),
      );

      for (final profession in ProfessionPresets.all) {
        expect(
          profession.characteristics,
          hasLength(2),
          reason: profession.presetKey,
        );
        for (final characteristic in profession.characteristics) {
          expect(
            characteristic.skills,
            hasLength(5),
            reason: characteristic.presetKey,
          );
          expect(
            characteristic.skills.where((skill) => skill.isTreeRoot),
            hasLength(1),
            reason: characteristic.presetKey,
          );
          final treeRoot = characteristic.skills.singleWhere(
            (skill) => skill.isTreeRoot,
          );
          expect(treeRoot.tree, hasLength(3), reason: treeRoot.presetKey);
        }
      }
    },
  );
}
