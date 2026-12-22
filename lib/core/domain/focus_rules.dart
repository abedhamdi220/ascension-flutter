import 'dart:math' as math;

import 'package:life_game/core/clock.dart';
import 'package:life_game/core/constants/economy_config.dart';
import 'package:life_game/core/domain/attention_rules.dart';

typedef TimeRewardCalculation = ({
  int rewardsEarned,
  double attentionGain,
  int remainingSeconds,
});

abstract final class FocusRules {
  static const int schulteGridSize = 5;
  static const int schulteCellCount = schulteGridSize * schulteGridSize;
  static const int stroopRounds = 15;

  static double spendLoss({
    required int lossPer10Min,
    required int durationSeconds,
  }) {
    if (lossPer10Min < EconomyConfig.spendLossMin ||
        lossPer10Min > EconomyConfig.spendLossMax) {
      throw ArgumentError.value(lossPer10Min, 'lossPer10Min');
    }
    if (durationSeconds < 0) {
      throw ArgumentError.value(durationSeconds, 'durationSeconds');
    }
    return lossPer10Min * durationSeconds / EconomyConfig.secondsPerPoint;
  }

  static int schulteScore({required int elapsedSeconds}) {
    if (elapsedSeconds < 0) {
      throw ArgumentError.value(elapsedSeconds, 'elapsedSeconds');
    }
    final raw = 100 - (elapsedSeconds - 25) * 2.5;
    return raw.clamp(0, 100).round();
  }

  static int stroopScore({
    required int correctAnswers,
    required int totalRounds,
    required int averageMilliseconds,
  }) {
    if (totalRounds != stroopRounds ||
        correctAnswers < 0 ||
        correctAnswers > totalRounds ||
        averageMilliseconds < 0) {
      throw ArgumentError('Invalid Stroop statistics.');
    }
    final accuracy = correctAnswers / totalRounds * 100;
    final timePenalty = math.max(0, (averageMilliseconds - 900) / 25);
    return (accuracy - timePenalty).clamp(0, 100).round();
  }

  static double skillImprovementAmount(int earnedSkillXp) {
    if (earnedSkillXp < 0) {
      throw ArgumentError.value(earnedSkillXp, 'earnedSkillXp');
    }
    return earnedSkillXp * EconomyConfig.attentionPerSkillXp;
  }

  static double recoveryAmount(int roundedScore) {
    if (roundedScore < 0 || roundedScore > 100) {
      throw ArgumentError.value(roundedScore, 'roundedScore');
    }
    return roundedScore * EconomyConfig.attentionPerRecoverScore;
  }

  /// Accumulates active play/training seconds and awards fixed focus gains
  /// whenever [thresholdSeconds] is reached.
  static TimeRewardCalculation accumulateTimeReward({
    required int currentSeconds,
    required int addedSeconds,
    required int thresholdSeconds,
    required double gainPerThreshold,
  }) {
    if (currentSeconds < 0) {
      throw ArgumentError.value(currentSeconds, 'currentSeconds');
    }
    if (addedSeconds < 0) {
      throw ArgumentError.value(addedSeconds, 'addedSeconds');
    }
    if (thresholdSeconds <= 0) {
      throw ArgumentError.value(thresholdSeconds, 'thresholdSeconds');
    }
    if (gainPerThreshold < 0 || !gainPerThreshold.isFinite) {
      throw ArgumentError.value(gainPerThreshold, 'gainPerThreshold');
    }
    final total = currentSeconds + addedSeconds;
    final rewardsEarned = total ~/ thresholdSeconds;
    final remainingSeconds = total % thresholdSeconds;
    return (
      rewardsEarned: rewardsEarned,
      attentionGain: rewardsEarned * gainPerThreshold,
      remainingSeconds: remainingSeconds,
    );
  }

  /// Returns the dayKey of the most recent 6:00 AM local-time decay checkpoint.
  static String latestDecayCycleKey(DateTime now) {
    final local = now.toLocal();
    final cycleDate = local.hour >= EconomyConfig.dailyAttentionDecayHour
        ? DateTime(local.year, local.month, local.day)
        : DateTime(local.year, local.month, local.day - 1);
    return DayKey.of(cycleDate);
  }

  /// Returns the local DateTime of the next upcoming 6:00 AM decay checkpoint.
  static DateTime nextDecayTime(DateTime now) {
    final local = now.toLocal();
    final todayAtDecayHour = DateTime(
      local.year,
      local.month,
      local.day,
      EconomyConfig.dailyAttentionDecayHour,
    );
    if (local.isBefore(todayAtDecayHour)) {
      return todayAtDecayHour;
    }
    return DateTime(
      local.year,
      local.month,
      local.day + 1,
      EconomyConfig.dailyAttentionDecayHour,
    );
  }

  /// Returns ordered missed decay dayKeys strictly after [lastDecayDay] up to
  /// and including the latest 6:00 AM cycle for [now]. Capped at the maximum
  /// number of decay cycles needed to go from 100% to 0%.
  static List<String> missedDecayCycleKeys({
    required String lastDecayDay,
    required DateTime now,
  }) {
    final currentKey = latestDecayCycleKey(now);
    final dayDiff = DayKey.daysBetween(lastDecayDay, currentKey);
    if (dayDiff <= 0) return const <String>[];

    final maxCycles =
        (EconomyConfig.maxAttention / EconomyConfig.dailyAttentionDecayAmount)
            .ceil();
    final startOffset = dayDiff > maxCycles ? dayDiff - maxCycles + 1 : 1;

    return List<String>.generate(
      dayDiff - startOffset + 1,
      (index) => DayKey.shift(lastDecayDay, startOffset + index),
      growable: false,
    );
  }

  static double applyDelta(double current, double delta) =>
      AttentionRules.clamp(current + delta);
}
