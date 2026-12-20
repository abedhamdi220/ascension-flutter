import 'package:life_game/core/clock.dart';
import 'package:life_game/core/constants/economy_config.dart';

class StreakSummary {
  const StreakSummary({required this.current, required this.best});

  final int current;
  final int best;
}

abstract final class StreakRules {
  static StreakSummary calculate({
    required Iterable<String> activeDayKeys,
    required String todayDayKey,
  }) {
    DayKey.parse(todayDayKey);
    final activeDays = <String>{};
    for (final dayKey in activeDayKeys) {
      try {
        DayKey.parse(dayKey);
      } on FormatException {

        continue;
      }
      if (dayKey.compareTo(todayDayKey) <= 0) activeDays.add(dayKey);
    }

    if (activeDays.isEmpty) return const StreakSummary(current: 0, best: 0);

    final firstDay = activeDays.reduce((a, b) => a.compareTo(b) <= 0 ? a : b);
    var day = firstDay;
    var earnedDays = 0;
    var best = 0;
    var current = 0;
    var isRunning = false;
    final missedDays = <String>[];

    while (day.compareTo(todayDayKey) <= 0) {
      final isActive = activeDays.contains(day);

      if (!isRunning) {
        if (isActive) {
          isRunning = true;
          earnedDays = 1;
          missedDays.clear();
        }
      } else if (isActive) {
        earnedDays++;
      } else {
        missedDays.removeWhere(
          (missedDay) =>
              DayKey.daysBetween(missedDay, day) >=
              EconomyConfig.streakGraceWindowDays,
        );
        missedDays.add(day);
        if (missedDays.length > EconomyConfig.streakGraceDays) {
          isRunning = false;
          earnedDays = 0;
          missedDays.clear();
        }
      }

      if (isRunning && earnedDays > best) best = earnedDays;
      if (day == todayDayKey) current = isRunning ? earnedDays : 0;
      day = DayKey.shift(day, 1);
    }

    return StreakSummary(current: current, best: best);
  }
}
