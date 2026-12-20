import 'package:life_game/core/constants/economy_config.dart';


abstract final class SkillCurve {
  static int totalFor(int level) {
    final safeLevel = level < 1 ? 1 : level;
    return _toIntExact(_totalForBigInt(safeLevel));
  }

  static int levelFor(int totalSkillXp) {
    final xp = BigInt.from(totalSkillXp < 0 ? 0 : totalSkillXp);

    var lower = 1;
    var upper = 2;
    while (_totalForBigInt(upper) <= xp) {
      lower = upper;
      upper *= 2;
    }

    while (upper - lower > 1) {
      final middle = lower + (upper - lower) ~/ 2;
      if (_totalForBigInt(middle) <= xp) {
        lower = middle;
      } else {
        upper = middle;
      }
    }
    return lower;
  }

  static double progressFor(int totalSkillXp) {
    final xp = BigInt.from(totalSkillXp < 0 ? 0 : totalSkillXp);
    final level = levelFor(totalSkillXp);
    final start = _totalForBigInt(level);
    final end = _totalForBigInt(level + 1);
    return ((xp - start).toDouble() / (end - start).toDouble())
        .clamp(0.0, 1.0)
        .toDouble();
  }

  static int currentLevelXp(int totalSkillXp) {
    final xp = totalSkillXp < 0 ? 0 : totalSkillXp;
    return xp - totalFor(levelFor(xp));
  }

  static int xpRequiredForNextLevel(int totalSkillXp) {
    final level = levelFor(totalSkillXp);

    return _toIntExact(
      _totalForBigInt(level + 1) - _totalForBigInt(level),
    );
  }

  static int _toIntExact(BigInt value) {
    final result = value.toInt();
    if (BigInt.from(result) != value) {
      throw RangeError('Skill XP value exceeds the supported integer range.');
    }
    return result;
  }

  static BigInt _totalForBigInt(int level) {
    final safeLevel = BigInt.from(level < 1 ? 1 : level);
    return BigInt.from(EconomyConfig.skillLevelCostFactor) *
        (safeLevel - BigInt.one) *
        safeLevel ~/
        BigInt.from(2);
  }
}
