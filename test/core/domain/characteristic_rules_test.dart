import 'package:flutter_test/flutter_test.dart';
import 'package:life_game/core/domain/characteristic_rules.dart';
import 'package:life_game/core/enums/skill_kind_enum.dart';
import 'package:life_game/core/models/skill_model.dart';

void main() {
  final skills = List<SkillModel>.generate(
    5,
    (index) => SkillModel.fromKind(
      id: 'skill-$index',
      kind: SkillKindEnum.foundation,
      name: 'Skill $index',
      order: index,
      remainderSeconds: 0,
      customActivities: const [],
      createdAt: 1,
    ),
  );

  test(
    'averages skill levels down and returns level one for an empty group',
    () {
      const levels = [3, 2, 2, 4, 1];
      final xp = <String, int>{
        for (var index = 0; index < skills.length; index++)
          skills[index].id: _xpForLevel(levels[index]),
      };

      expect(CharacteristicRules.levelFor(skills, (id) => xp[id]!), 2);
      expect(CharacteristicRules.levelFor(const [], (_) => 0), 1);
    },
  );

  test('averages characteristic levels as groups rather than flattening all skills', () {
    final firstGroup = [skills[0], skills[1]];
    final secondGroup = [skills[2]];
    final xp = <String, int>{
      skills[0].id: _xpForLevel(1),
      skills[1].id: _xpForLevel(3),
      skills[2].id: _xpForLevel(5),
    };

    // Characteristic levels are 2 and 5; the overall level is their floor mean.
    expect(
      CharacteristicRules.levelForGroups([
        firstGroup,
        secondGroup,
      ], (id) => xp[id]!),
      3,
    );
    expect(CharacteristicRules.levelForGroups(const [], (_) => 0), 1);
  });

  test('averages skill progress and handles empty groups', () {
    final xp = <String, int>{for (final skill in skills) skill.id: 50};
    expect(
      CharacteristicRules.progressFor(skills, (id) => xp[id]!),
      closeTo(0.5, 1e-9),
    );
    expect(CharacteristicRules.progressFor(const [], (_) => 0), 0);
  });
}

int _xpForLevel(int level) => 100 * (level - 1) * level ~/ 2;
