import 'package:life_game/core/clock.dart';
import 'package:life_game/core/constants/economy_config.dart';
import 'package:life_game/core/enums/project_txn_type_enum.dart';
import 'package:life_game/core/enums/skill_kind_enum.dart';
import 'package:life_game/core/enums/stats_period_enum.dart';
import 'package:life_game/core/models/goal_model.dart';
import 'package:life_game/core/models/points_entry_model.dart';
import 'package:life_game/core/models/project_txn_model.dart';
import 'package:life_game/core/models/session_model.dart';
import 'package:life_game/core/models/statistics_data.dart';

class StatsPeriodBucket {
  const StatsPeriodBucket({
    required this.startDay,
    required this.endDay,
    required this.label,
  });

  final String startDay;
  final String endDay;
  final String label;
}

class StatsPeriodRange {
  const StatsPeriodRange({
    required this.startDay,
    required this.endDay,
    required this.previousStartDay,
    required this.previousEndDay,
    required this.buckets,
  });

  final String startDay;
  final String endDay;
  final String previousStartDay;
  final String previousEndDay;
  final List<StatsPeriodBucket> buckets;
}

abstract final class StatsRules {
  static StatsPeriodRange rangeFor(StatsPeriodEnum period, String todayDayKey) {
    final today = DayKey.parse(todayDayKey);
    switch (period) {
      case StatsPeriodEnum.week:
        final start = DayKey.shift(todayDayKey, -6);
        final previousStart = DayKey.shift(todayDayKey, -13);
        final previousEnd = DayKey.shift(todayDayKey, -7);
        return StatsPeriodRange(
          startDay: start,
          endDay: todayDayKey,
          previousStartDay: previousStart,
          previousEndDay: previousEnd,
          buckets: List.unmodifiable([
            for (var i = 0; i < 7; i++)
              _bucket(
                DayKey.shift(start, i),
                DayKey.shift(start, i),
                _dayLabel(DayKey.shift(start, i)),
              ),
          ]),
        );
      case StatsPeriodEnum.month:
        final start = DayKey.shift(todayDayKey, -29);
        final previousStart = DayKey.shift(todayDayKey, -59);
        final previousEnd = DayKey.shift(todayDayKey, -30);
        final buckets = <StatsPeriodBucket>[];
        for (var i = 0; i < 6; i++) {
          final bucketStart = DayKey.shift(start, i * 5);
          final rawEnd = DayKey.shift(bucketStart, 4);
          final bucketEnd = rawEnd.compareTo(todayDayKey) > 0
              ? todayDayKey
              : rawEnd;
          buckets.add(_bucket(bucketStart, bucketEnd, _dayLabel(bucketStart)));
        }
        return StatsPeriodRange(
          startDay: start,
          endDay: todayDayKey,
          previousStartDay: previousStart,
          previousEndDay: previousEnd,
          buckets: List.unmodifiable(buckets),
        );
      case StatsPeriodEnum.year:
        final currentMonthStart = DateTime(today.year, today.month, 1);
        final startMonth = DateTime(
          currentMonthStart.year,
          currentMonthStart.month - 11,
          1,
        );
        final previousStartMonth = DateTime(
          startMonth.year,
          startMonth.month - 12,
          1,
        );
        final previousEnd = DateTime(startMonth.year, startMonth.month, 0);
        final buckets = <StatsPeriodBucket>[];
        for (var i = 0; i < 12; i++) {
          final monthStart = DateTime(startMonth.year, startMonth.month + i, 1);
          final nextMonth = DateTime(monthStart.year, monthStart.month + 1, 1);
          final rawEnd = nextMonth.subtract(const Duration(days: 1));
          final bucketEnd = rawEnd.isAfter(today) ? today : rawEnd;
          buckets.add(
            _bucket(
              DayKey.of(monthStart),
              DayKey.of(bucketEnd),
              _monthLabel(monthStart),
            ),
          );
        }
        return StatsPeriodRange(
          startDay: DayKey.of(startMonth),
          endDay: todayDayKey,
          previousStartDay: DayKey.of(previousStartMonth),
          previousEndDay: DayKey.of(previousEnd),
          buckets: List.unmodifiable(buckets),
        );
    }
  }

  static StatisticsData calculate({
    required StatsPeriodEnum period,
    required String todayDayKey,
    required Iterable<SessionModel> sessions,
    required Iterable<PointsEntryModel> points,
    required Iterable<ProjectTxnModel> transactions,
    required Iterable<GoalModel> goals,
    required Map<String, SkillKindEnum> skillKindsById,
  }) {
    final range = rangeFor(period, todayDayKey);
    final sessionList = sessions.where(_isValidSession).toList(growable: false);
    final pointList = points.where(_isValidPoint).toList(growable: false);
    final transactionList = transactions
        .where(_isValidTransaction)
        .toList(growable: false);

    bool inside(String day, String start, String end) =>
        day.compareTo(start) >= 0 && day.compareTo(end) <= 0;

    double durationFor(
      String start,
      String end, {
      bool professionOnly = false,
    }) {
      var seconds = 0;
      for (final session in sessionList) {
        if (!inside(session.dayKey, start, end)) continue;
        if (professionOnly) {
          final kind = _sessionKind(session, skillKindsById);
          if (kind != SkillKindEnum.profession) continue;
        }
        seconds += session.activeSeconds;
      }
      return seconds / 3600;
    }

    int foundationXpFor(String start, String end) {
      var total = 0;
      for (final entry in pointList) {
        if (!inside(entry.dayKey, start, end)) continue;
        if (_pointKind(entry, skillKindsById) == SkillKindEnum.foundation) {
          total += entry.skillXp;
        }
      }
      return total;
    }

    int skillXpFor(String start, String end) {
      var total = 0;
      for (final entry in pointList) {
        if (inside(entry.dayKey, start, end)) total += entry.skillXp;
      }
      return total;
    }

    int businessGrowthFor(String start, String end) {
      var net = 0;
      for (final transaction in transactionList) {
        if (!inside(transaction.dayKey, start, end)) continue;
        switch (transaction.typeOrNull) {
          case ProjectTxnTypeEnum.sell:
            net += transaction.amountCents;
            break;
          case ProjectTxnTypeEnum.promote:
          case ProjectTxnTypeEnum.purchase:
            net -= transaction.amountCents;
            break;
          case ProjectTxnTypeEnum.newCustomer:
          case null:
            break;
        }
      }
      return net;
    }

    var completedGoals = 0;
    for (final goal in goals) {
      final at = goal.completedAt;
      if (at == null || at <= 0) continue;
      try {
        final completedDay = DayKey.of(
          DateTime.fromMillisecondsSinceEpoch(at, isUtc: true).toLocal(),
        );
        if (inside(completedDay, range.startDay, range.endDay)) {
          completedGoals++;
        }
      } on RangeError {
        // Ignore malformed persisted timestamps; this report skips that record.
      }
    }

    final currentFoundationXp = foundationXpFor(range.startDay, range.endDay);
    final previousFoundationXp = foundationXpFor(
      range.previousStartDay,
      range.previousEndDay,
    );
    final fitnessPercent = previousFoundationXp == 0
        ? null
        : ((currentFoundationXp - previousFoundationXp) *
                  100 /
                  previousFoundationXp)
              .round();

    final labels = <String>[];
    final chart = <double>[];
    for (final bucket in range.buckets) {
      labels.add(bucket.label);
      chart.add(durationFor(bucket.startDay, bucket.endDay));
    }

    return StatisticsData(
      period: period,
      focusHours: durationFor(range.startDay, range.endDay),
      learningHours: durationFor(
        range.startDay,
        range.endDay,
        professionOnly: true,
      ),
      skillXp: skillXpFor(range.startDay, range.endDay),
      fitnessChangePercent: fitnessPercent,
      businessGrowthCents: businessGrowthFor(range.startDay, range.endDay),
      completedGoals: completedGoals,
      chartLabels: List.unmodifiable(labels),
      focusHoursByBucket: List.unmodifiable(chart),
    );
  }

  static SkillKindEnum? _sessionKind(
    SessionModel session,
    Map<String, SkillKindEnum> skillKindsById,
  ) => _parseKind(session.skillKindKey) ?? skillKindsById[session.skillId];

  static SkillKindEnum? _pointKind(
    PointsEntryModel entry,
    Map<String, SkillKindEnum> skillKindsById,
  ) =>
      _parseKind(entry.skillKindKey) ??
      (entry.skillId == null ? null : skillKindsById[entry.skillId]);

  static SkillKindEnum? _parseKind(String? value) {
    for (final kind in SkillKindEnum.values) {
      if (kind.name == value) return kind;
    }
    return null;
  }

  static bool _isValidSession(SessionModel session) {
    if (session.id.trim().isEmpty ||
        session.skillId.trim().isEmpty ||
        session.activeSeconds <= 0 ||
        session.startedAt <= 0 ||
        session.endedAt < session.startedAt ||
        session.skillXp < 0 ||
        session.characterXp < 0 ||
        ![1, 2, 3].contains(session.weight)) {
      return false;
    }
    try {
      DayKey.parse(session.dayKey);
    } on FormatException {
      return false;
    }
    return true;
  }

  static bool _isValidPoint(PointsEntryModel entry) {
    if (entry.at <= 0 ||
        entry.skillXp < 0 ||
        entry.characterXp < 0 ||
        (entry.skillXp == 0 && entry.characterXp == 0) ||
        ![1, 2, 3].contains(entry.weight) ||
        entry.sourceOrNull == null ||
        (entry.skillXp > 0 &&
            (entry.skillId == null || entry.skillId!.trim().isEmpty))) {
      return false;
    }
    try {
      DayKey.parse(entry.dayKey);
    } on FormatException {
      return false;
    }
    return true;
  }

  static bool _isValidTransaction(ProjectTxnModel transaction) {
    final type = transaction.typeOrNull;
    if (transaction.id.trim().isEmpty ||
        transaction.projectId.trim().isEmpty ||
        transaction.at <= 0 ||
        transaction.amountCents < 0 ||
        transaction.amountCents > EconomyConfig.maxMoneyCents ||
        type == null) {
      return false;
    }
    if (type == ProjectTxnTypeEnum.newCustomer) {
      if (transaction.amountCents != 0) return false;
    } else if (transaction.amountCents == 0) {
      return false;
    }
    try {
      DayKey.parse(transaction.dayKey);
    } on FormatException {
      return false;
    }
    return true;
  }

  static StatsPeriodBucket _bucket(String start, String end, String label) =>
      StatsPeriodBucket(startDay: start, endDay: end, label: label);

  static String _dayLabel(String dayKey) {
    final date = DayKey.parse(dayKey);
    return '${date.month}/${date.day}';
  }

  static String _monthLabel(DateTime month) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return months[month.month - 1];
  }
}
