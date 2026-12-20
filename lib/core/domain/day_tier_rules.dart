import 'package:life_game/core/constants/economy_config.dart';
import 'package:life_game/core/enums/day_tier_enum.dart';

class DailyTierRequirements {
  const DailyTierRequirements({
    required this.epicMinSalesCents,
    required this.legendaryMinHeartSkillXp,
  });

  const DailyTierRequirements.defaults()
    : epicMinSalesCents = EconomyConfig.dayTierEpicMinSalesCentsDefault,
      legendaryMinHeartSkillXp =
          EconomyConfig.dayTierLegendaryMinHeartSkillXpDefault;

  final int epicMinSalesCents;
  final int legendaryMinHeartSkillXp;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DailyTierRequirements &&
          other.epicMinSalesCents == epicMinSalesCents &&
          other.legendaryMinHeartSkillXp == legendaryMinHeartSkillXp;

  @override
  int get hashCode =>
      Object.hash(epicMinSalesCents, legendaryMinHeartSkillXp);
}

class DayTierProgress {
  const DayTierProgress({
    required this.tier,
    required this.nextTier,
    required this.remaining,
    this.epicSalesMet = false,
    this.legendaryHeartMet = false,
    this.salesCents = 0,
    this.heartSkillXp = 0,
    this.requirements = const DailyTierRequirements.defaults(),
  });

  final DayTierEnum tier;
  final DayTierEnum? nextTier;
  final int? remaining;
  final bool epicSalesMet;
  final bool legendaryHeartMet;
  final int salesCents;
  final int heartSkillXp;
  final DailyTierRequirements requirements;
}

abstract final class DayTierRules {
  static DayTierProgress evaluate(
    int characterXp, {
    int salesCents = 0,
    int heartSkillXp = 0,
    DailyTierRequirements requirements =
        const DailyTierRequirements.defaults(),
  }) {
    final xp = characterXp < 0 ? 0 : characterXp;
    final safeSalesCents = salesCents < 0 ? 0 : salesCents;
    final safeHeartSkillXp = heartSkillXp < 0 ? 0 : heartSkillXp;
    final epicSalesMet = safeSalesCents >= requirements.epicMinSalesCents;
    final legendaryHeartMet =
        safeHeartSkillXp >= requirements.legendaryMinHeartSkillXp;

    if (xp <= EconomyConfig.dayTierMaxBlackIron) {
      return DayTierProgress(
        tier: DayTierEnum.blackIron,
        nextTier: DayTierEnum.bronze,
        remaining: EconomyConfig.dayTierMaxBlackIron + 1 - xp,
        epicSalesMet: epicSalesMet,
        legendaryHeartMet: legendaryHeartMet,
        salesCents: safeSalesCents,
        heartSkillXp: safeHeartSkillXp,
        requirements: requirements,
      );
    }
    if (xp <= EconomyConfig.dayTierMaxBronze) {
      return DayTierProgress(
        tier: DayTierEnum.bronze,
        nextTier: DayTierEnum.silver,
        remaining: EconomyConfig.dayTierMaxBronze + 1 - xp,
        epicSalesMet: epicSalesMet,
        legendaryHeartMet: legendaryHeartMet,
        salesCents: safeSalesCents,
        heartSkillXp: safeHeartSkillXp,
        requirements: requirements,
      );
    }
    if (xp <= EconomyConfig.dayTierMaxSilver) {
      return DayTierProgress(
        tier: DayTierEnum.silver,
        nextTier: DayTierEnum.gold,
        remaining: EconomyConfig.dayTierMaxSilver + 1 - xp,
        epicSalesMet: epicSalesMet,
        legendaryHeartMet: legendaryHeartMet,
        salesCents: safeSalesCents,
        heartSkillXp: safeHeartSkillXp,
        requirements: requirements,
      );
    }
    if (xp <= EconomyConfig.dayTierMaxGold) {
      return DayTierProgress(
        tier: DayTierEnum.gold,
        nextTier: DayTierEnum.epic,
        remaining: EconomyConfig.dayTierMaxGold + 1 - xp,
        epicSalesMet: epicSalesMet,
        legendaryHeartMet: legendaryHeartMet,
        salesCents: safeSalesCents,
        heartSkillXp: safeHeartSkillXp,
        requirements: requirements,
      );
    }
    if (xp <= EconomyConfig.dayTierMaxEpic) {
      if (!epicSalesMet) {
        return DayTierProgress(
          tier: DayTierEnum.gold,
          nextTier: DayTierEnum.epic,
          remaining: 0,
          epicSalesMet: false,
          legendaryHeartMet: legendaryHeartMet,
          salesCents: safeSalesCents,
          heartSkillXp: safeHeartSkillXp,
          requirements: requirements,
        );
      }
      return DayTierProgress(
        tier: DayTierEnum.epic,
        nextTier: DayTierEnum.legendary,
        remaining: EconomyConfig.dayTierMaxEpic + 1 - xp,
        epicSalesMet: true,
        legendaryHeartMet: legendaryHeartMet,
        salesCents: safeSalesCents,
        heartSkillXp: safeHeartSkillXp,
        requirements: requirements,
      );
    }

    if (!epicSalesMet) {
      return DayTierProgress(
        tier: DayTierEnum.gold,
        nextTier: DayTierEnum.epic,
        remaining: 0,
        epicSalesMet: false,
        legendaryHeartMet: legendaryHeartMet,
        salesCents: safeSalesCents,
        heartSkillXp: safeHeartSkillXp,
        requirements: requirements,
      );
    }
    if (!legendaryHeartMet) {
      return DayTierProgress(
        tier: DayTierEnum.epic,
        nextTier: DayTierEnum.legendary,
        remaining: 0,
        epicSalesMet: true,
        legendaryHeartMet: false,
        salesCents: safeSalesCents,
        heartSkillXp: safeHeartSkillXp,
        requirements: requirements,
      );
    }
    return DayTierProgress(
      tier: DayTierEnum.legendary,
      nextTier: null,
      remaining: null,
      epicSalesMet: true,
      legendaryHeartMet: true,
      salesCents: safeSalesCents,
      heartSkillXp: safeHeartSkillXp,
      requirements: requirements,
    );
  }
}
