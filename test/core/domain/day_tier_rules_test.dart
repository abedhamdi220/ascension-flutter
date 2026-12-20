import 'package:flutter_test/flutter_test.dart';
import 'package:life_game/core/domain/day_tier_rules.dart';
import 'package:life_game/core/enums/day_tier_enum.dart';

void main() {
  test('applies daily rank limits inclusively', () {
    expect(DayTierRules.evaluate(0).tier, DayTierEnum.low);
    expect(DayTierRules.evaluate(5).tier, DayTierEnum.low);
    expect(DayTierRules.evaluate(6).tier, DayTierEnum.middle);
    expect(DayTierRules.evaluate(10).tier, DayTierEnum.middle);
    expect(DayTierRules.evaluate(11).tier, DayTierEnum.high);
    expect(DayTierRules.evaluate(20).tier, DayTierEnum.high);
    expect(DayTierRules.evaluate(21).tier, DayTierEnum.extraordinary);
  });

  test('reports remaining XP only when another rank exists', () {
    expect(DayTierRules.evaluate(5).remaining, 1);
    expect(DayTierRules.evaluate(10).remaining, 1);
    expect(DayTierRules.evaluate(20).remaining, 1);
    expect(DayTierRules.evaluate(21).nextTier, isNull);
    expect(DayTierRules.evaluate(21).remaining, isNull);
  });
}
