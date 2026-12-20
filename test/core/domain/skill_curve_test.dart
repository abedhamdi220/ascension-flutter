import 'package:flutter_test/flutter_test.dart';
import 'package:life_game/core/domain/skill_curve.dart';

void main() {
  test('uses cumulative 100 times level costs', () {
    expect(SkillCurve.totalFor(1), 0);
    expect(SkillCurve.totalFor(2), 100);
    expect(SkillCurve.totalFor(3), 300);
    expect(SkillCurve.totalFor(60), 177000);
    expect(SkillCurve.totalFor(61), 183000);
  });

  test('handles exact level boundaries without a maximum skill level', () {
    expect(SkillCurve.levelFor(99), 1);
    expect(SkillCurve.progressFor(99), closeTo(0.99, 1e-9));
    expect(SkillCurve.levelFor(100), 2);
    expect(SkillCurve.levelFor(300), 3);
    expect(SkillCurve.levelFor(177000), 60);
    expect(SkillCurve.progressFor(177000), 0);
    expect(SkillCurve.totalFor(61), 183000);
    expect(SkillCurve.levelFor(183000), 61);
    expect(SkillCurve.progressFor(183000), 0);
    expect(SkillCurve.totalFor(62), 189100);
    expect(SkillCurve.levelFor(189099), 61);
    expect(SkillCurve.levelFor(189100), 62);
  });

  test('keeps the next-level cost correct near the int XP boundary', () {
    const largestPositiveInt = 0x7fffffffffffffff;
    final level = SkillCurve.levelFor(largestPositiveInt);

    expect(
      SkillCurve.totalFor(level),
      lessThanOrEqualTo(largestPositiveInt),
    );
    expect(
      SkillCurve.xpRequiredForNextLevel(largestPositiveInt),
      100 * level,
    );
  });

  test('supports high levels and exposes current-level point counts', () {
    final xpAtLevel1000 = SkillCurve.totalFor(1000);

    expect(SkillCurve.levelFor(xpAtLevel1000), 1000);
    expect(SkillCurve.currentLevelXp(xpAtLevel1000 + 60), 60);
    expect(SkillCurve.xpRequiredForNextLevel(xpAtLevel1000 + 60), 100000);
  });
}
