import 'package:life_game/core/clock.dart';
import 'package:life_game/core/constants/economy_config.dart';
import 'package:life_game/core/domain/attention_rules.dart';
import 'package:life_game/core/domain/day_tier_rules.dart';
import 'package:life_game/core/enums/project_txn_type_enum.dart';
import 'package:life_game/core/enums/skill_kind_enum.dart';
import 'package:life_game/core/models/attention_record_model.dart';
import 'package:life_game/core/models/daily_report_data.dart';
import 'package:life_game/core/models/goal_model.dart';
import 'package:life_game/core/models/points_entry_model.dart';
import 'package:life_game/core/models/project_txn_model.dart';

abstract final class DailyReportRules {
  /// Computes the validated day-scoped inputs used to evaluate a daily rank.
  /// Shared by HomeController and DailyReportRules so both surfaces always
  /// apply identical validation rules to points and sales transactions.
  static ({int dailyCharacterXp, int salesCents, int heartSkillXp})
  collectRankInputs({
    required String dayKey,
    required Iterable<PointsEntryModel> points,
    required Iterable<ProjectTxnModel> businessTransactions,
    Set<String> heartRootSkillIds = const {},
  }) {
    DayKey.parse(dayKey);
    var totalCharacterXp = 0;
    var heartSkillXp = 0;
    for (final entry in points) {
      if (!_isValidPointEntry(entry) || entry.dayKey != dayKey) continue;
      totalCharacterXp += entry.characterXp;
      final skillId = entry.skillId;
      if (skillId != null &&
          heartRootSkillIds.contains(skillId) &&
          entry.skillXp > 0) {
        heartSkillXp += entry.skillXp;
      }
    }
    var salesCents = 0;
    for (final transaction in businessTransactions) {
      if (!_isValidBusinessTransaction(transaction) ||
          transaction.dayKey != dayKey) {
        continue;
      }
      if (transaction.typeOrNull == ProjectTxnTypeEnum.sell &&
          transaction.amountCents > 0 &&
          transaction.amountCents <= EconomyConfig.maxMoneyCents) {
        salesCents += transaction.amountCents;
      }
    }
    return (
      dailyCharacterXp: totalCharacterXp,
      salesCents: salesCents,
      heartSkillXp: heartSkillXp,
    );
  }

  static DailyReportData calculate({
    required String dayKey,
    required Iterable<PointsEntryModel> points,
    required Iterable<AttentionRecordModel> attentionRecords,
    required Iterable<ProjectTxnModel> businessTransactions,
    required Iterable<GoalModel> goals,
    required Map<String, SkillKindEnum> skillKindsById,
    Set<String> heartRootSkillIds = const {},
    DailyTierRequirements tierRequirements =
        const DailyTierRequirements.defaults(),
  }) {
    final rankInputs = collectRankInputs(
      dayKey: dayKey,
      points: points,
      businessTransactions: businessTransactions,
      heartRootSkillIds: heartRootSkillIds,
    );

    var foundationXp = 0;
    var professionXp = 0;
    for (final entry in points) {
      if (!_isValidPointEntry(entry) || entry.dayKey != dayKey) continue;
      final skillId = entry.skillId;
      if (skillId == null) continue;
      final skillKind = entry.skillKindOrNull ?? skillKindsById[skillId];
      switch (skillKind) {
        case SkillKindEnum.foundation:
          foundationXp += entry.characterXp;
          break;
        case SkillKindEnum.profession:
          professionXp += entry.characterXp;
          break;
        case null:
          break;
      }
    }

    final validAttentionEntries =
        <({int index, AttentionRecordModel record})>[];
    var index = 0;
    for (final record in attentionRecords) {
      final currentIndex = index++;
      if (record.at <= 0 || !record.after.isFinite) continue;
      try {
        DayKey.parse(record.dayKey);
      } on FormatException {
        continue;
      }
      if (record.dayKey.compareTo(dayKey) <= 0) {
        validAttentionEntries.add((index: currentIndex, record: record));
      }
    }
    validAttentionEntries.sort((a, b) {
      final byTime = a.record.at.compareTo(b.record.at);
      return byTime != 0 ? byTime : a.index.compareTo(b.index);
    });
    var attention = EconomyConfig.initialAttention;
    if (validAttentionEntries.isNotEmpty) {
      attention = AttentionRules.clamp(validAttentionEntries.last.record.after);
    }

    var newCustomers = 0;
    for (final transaction in businessTransactions) {
      if (!_isValidBusinessTransaction(transaction) ||
          transaction.dayKey != dayKey) {
        continue;
      }
      if (transaction.typeOrNull == ProjectTxnTypeEnum.newCustomer &&
          transaction.amountCents == 0) {
        newCustomers++;
      }
    }

    final completedGoalNames = <String>[];
    for (final goal in goals) {
      final completedAt = goal.completedAt;
      if (completedAt == null || completedAt <= 0) continue;
      try {
        final completedDay = DayKey.of(
          DateTime.fromMillisecondsSinceEpoch(
            completedAt,
            isUtc: true,
          ).toLocal(),
        );
        if (completedDay == dayKey) completedGoalNames.add(goal.name);
      } on RangeError {
        // Ignore malformed persisted timestamps; this report skips that record.
      }
    }
    completedGoalNames.sort();

    return DailyReportData(
      dayKey: dayKey,
      totalCharacterXp: rankInputs.dailyCharacterXp,
      rank: DayTierRules.evaluate(
        rankInputs.dailyCharacterXp,
        salesCents: rankInputs.salesCents,
        heartSkillXp: rankInputs.heartSkillXp,
        requirements: tierRequirements,
      ),
      attention: attention,
      attentionZone: AttentionRules.zoneFor(attention),
      foundationCharacterXp: foundationXp,
      professionCharacterXp: professionXp,
      newCustomers: newCustomers,
      salesCents: rankInputs.salesCents,
      completedGoalNames: List.unmodifiable(completedGoalNames),
      heartSkillXp: rankInputs.heartSkillXp,
    );
  }

  static List<String> availableDayKeys({
    required Iterable<PointsEntryModel> points,
    required String todayDayKey,
  }) {
    DayKey.parse(todayDayKey);
    final recordedDays =
        points
            .where(_isValidPointEntry)
            .map((entry) => entry.dayKey)
            .where((key) => key.compareTo(todayDayKey) <= 0)
            .toSet()
            .toList()
          ..sort();
    if (recordedDays.isEmpty) return const [];

    final firstDay = recordedDays.first;
    final count = DayKey.daysBetween(firstDay, todayDayKey) + 1;
    if (count <= 0) return const [];
    return List.unmodifiable([
      for (var offset = 0; offset < count; offset++)
        DayKey.shift(todayDayKey, -offset),
    ]);
  }

  static bool hasLedgerEntryOn({
    required Iterable<PointsEntryModel> points,
    required String dayKey,
  }) {
    DayKey.parse(dayKey);
    return points.any(
      (entry) => _isValidPointEntry(entry) && entry.dayKey == dayKey,
    );
  }

  static String? yesterdayToPresent({
    required Iterable<PointsEntryModel> points,
    required String todayDayKey,
    required String? lastCheckedDayKey,
  }) {
    DayKey.parse(todayDayKey);
    if (lastCheckedDayKey != null) {
      DayKey.parse(lastCheckedDayKey);
      if (lastCheckedDayKey.compareTo(todayDayKey) >= 0) return null;
    }
    final yesterday = DayKey.shift(todayDayKey, -1);
    return hasLedgerEntryOn(points: points, dayKey: yesterday)
        ? yesterday
        : null;
  }

  static bool _isValidPointEntry(PointsEntryModel entry) {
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

  static bool _isValidBusinessTransaction(ProjectTxnModel transaction) {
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
}
