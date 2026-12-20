import 'package:flutter_test/flutter_test.dart';
import 'package:life_game/core/domain/day_tier_rules.dart';
import 'package:life_game/core/enums/day_tier_enum.dart';

void main() {
  test('applies daily rank limits inclusively with defaults', () {
    expect(DayTierRules.evaluate(0).tier, DayTierEnum.blackIron);
    expect(DayTierRules.evaluate(5).tier, DayTierEnum.blackIron);
    expect(DayTierRules.evaluate(6).tier, DayTierEnum.bronze);
    expect(DayTierRules.evaluate(10).tier, DayTierEnum.bronze);
    expect(DayTierRules.evaluate(11).tier, DayTierEnum.silver);
    expect(DayTierRules.evaluate(15).tier, DayTierEnum.silver);
    expect(DayTierRules.evaluate(16).tier, DayTierEnum.gold);
    expect(DayTierRules.evaluate(20).tier, DayTierEnum.gold);

    expect(
      DayTierRules.evaluate(21, salesCents: 500).tier,
      DayTierEnum.epic,
    );
    expect(
      DayTierRules.evaluate(25, salesCents: 500).tier,
      DayTierEnum.epic,
    );
    expect(
      DayTierRules.evaluate(26, salesCents: 500, heartSkillXp: 4).tier,
      DayTierEnum.legendary,
    );
  });

  test('gates Epic on daily sales amount and Legendary on Heart skill XP', () {
    final blockedEpic = DayTierRules.evaluate(25, salesCents: 499);
    expect(blockedEpic.tier, DayTierEnum.gold);
    expect(blockedEpic.nextTier, DayTierEnum.epic);
    expect(blockedEpic.remaining, 0);
    expect(blockedEpic.epicSalesMet, isFalse);

    final blockedEpicAt26 = DayTierRules.evaluate(
      26,
      salesCents: 499,
      heartSkillXp: 10,
    );
    expect(blockedEpicAt26.tier, DayTierEnum.gold);
    expect(blockedEpicAt26.nextTier, DayTierEnum.epic);
    expect(blockedEpicAt26.remaining, 0);

    final blockedLegendary = DayTierRules.evaluate(
      26,
      salesCents: 500,
      heartSkillXp: 3,
    );
    expect(blockedLegendary.tier, DayTierEnum.epic);
    expect(blockedLegendary.nextTier, DayTierEnum.legendary);
    expect(blockedLegendary.remaining, 0);
    expect(blockedLegendary.epicSalesMet, isTrue);
    expect(blockedLegendary.legendaryHeartMet, isFalse);
  });

  test('supports custom Epic and Legendary requirements', () {
    const custom = DailyTierRequirements(
      epicMinSalesCents: 1000,
      legendaryMinHeartSkillXp: 6,
    );
    expect(
      DayTierRules.evaluate(22, salesCents: 999, requirements: custom).tier,
      DayTierEnum.gold,
    );
    expect(
      DayTierRules.evaluate(
        26,
        salesCents: 1000,
        heartSkillXp: 5,
        requirements: custom,
      ).tier,
      DayTierEnum.epic,
    );
    expect(
      DayTierRules.evaluate(
        26,
        salesCents: 1000,
        heartSkillXp: 6,
        requirements: custom,
      ).tier,
      DayTierEnum.legendary,
    );
  });

  test('reports remaining XP only when another rank exists', () {
    expect(DayTierRules.evaluate(5).remaining, 1);
    expect(DayTierRules.evaluate(10).remaining, 1);
    expect(DayTierRules.evaluate(15).remaining, 1);
    expect(DayTierRules.evaluate(20).remaining, 1);
    expect(DayTierRules.evaluate(25, salesCents: 500).remaining, 1);

    final legendary = DayTierRules.evaluate(
      26,
      salesCents: 500,
      heartSkillXp: 4,
    );
    expect(legendary.nextTier, isNull);
    expect(legendary.remaining, isNull);
  });
}
