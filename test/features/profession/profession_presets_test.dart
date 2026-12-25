import 'package:flutter_test/flutter_test.dart';
import 'package:life_game/features/profession/domain/profession_presets.dart';

void main() {
  test('Profession catalog has unique, complete preset trees', () {
    expect(ProfessionPresets.all, hasLength(6));
    expect(
      ProfessionPresets.all.map((item) => item.presetKey).toSet(),
      hasLength(ProfessionPresets.all.length),
    );

    final characteristicKeys = <String>{};
    final skillKeys = <String>{};
    final treeKeys = <String>{};

    for (final profession in ProfessionPresets.all) {
      expect(
        profession.characteristics,
        hasLength(2),
        reason: profession.presetKey,
      );

      for (final characteristic in profession.characteristics) {
        expect(
          characteristicKeys.add(characteristic.presetKey),
          isTrue,
          reason: 'Duplicate characteristic key: ${characteristic.presetKey}',
        );
        expect(
          characteristic.skills,
          hasLength(5),
          reason: characteristic.presetKey,
        );

        final treeRoots = characteristic.skills
            .where((skill) => skill.isTreeRoot)
            .toList(growable: false);
        expect(treeRoots, hasLength(1), reason: characteristic.presetKey);

        for (final skill in characteristic.skills) {
          expect(
            skillKeys.add(skill.presetKey),
            isTrue,
            reason: 'Duplicate skill key: ${skill.presetKey}',
          );
        }

        final treeRoot = treeRoots.single;
        expect(treeRoot.tree, hasLength(3), reason: treeRoot.presetKey);
        for (final node in treeRoot.tree) {
          expect(
            treeKeys.add(node.presetKey),
            isTrue,
            reason: 'Duplicate tree key: ${node.presetKey}',
          );
        }
      }
    }
  });
}
