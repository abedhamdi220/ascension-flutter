import 'package:life_game/core/constants/economy_config.dart';
import 'package:life_game/core/enums/day_tier_enum.dart';

class DayTierProgress {
  const DayTierProgress({
    required this.tier,
    required this.nextTier,
    required this.remaining,
  });

  final DayTierEnum tier;
  final DayTierEnum? nextTier;
  final int? remaining;
}

abstract final class DayTierRules {
  static DayTierProgress evaluate(int characterXp) {
    final xp = characterXp < 0 ? 0 : characterXp;
    if (xp <= EconomyConfig.dayTierMaxLow) {
      return DayTierProgress(
        tier: DayTierEnum.low,
        nextTier: DayTierEnum.middle,
        remaining: EconomyConfig.dayTierMaxLow + 1 - xp,
      );
    }
    if (xp <= EconomyConfig.dayTierMaxMiddle) {
      return DayTierProgress(
        tier: DayTierEnum.middle,
        nextTier: DayTierEnum.high,
        remaining: EconomyConfig.dayTierMaxMiddle + 1 - xp,
      );
    }
    if (xp <= EconomyConfig.dayTierMaxHigh) {
      return DayTierProgress(
        tier: DayTierEnum.high,
        nextTier: DayTierEnum.extraordinary,
        remaining: EconomyConfig.dayTierMaxHigh + 1 - xp,
      );
    }
    return const DayTierProgress(
      tier: DayTierEnum.extraordinary,
      nextTier: null,
      remaining: null,
    );
  }
}
