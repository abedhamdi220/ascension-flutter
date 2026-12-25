import 'package:hive_ce/hive.dart';
import 'package:life_game/core/constants/constants.dart';

/// Persisted snapshot of the configurable daily-rank thresholds that applied
/// on a specific calendar day, keeping historical reports immutable.
@HiveType(typeId: HiveTypeIds.dailyRankSnapshot)
class DailyRankSnapshotModel {
  static const int currentRulesVersion = 1;

  const DailyRankSnapshotModel({
    required this.dayKey,
    required this.epicMinSalesCents,
    required this.legendaryMinHeartSkillXp,
    required this.recordedAt,
    this.rulesVersion = currentRulesVersion,
  });

  @HiveField(0)
  final String dayKey;

  @HiveField(1)
  final int epicMinSalesCents;

  @HiveField(2)
  final int legendaryMinHeartSkillXp;

  @HiveField(3)
  final int recordedAt;

  @HiveField(4)
  final int rulesVersion;

  DailyRankSnapshotModel copyWith({
    int? epicMinSalesCents,
    int? legendaryMinHeartSkillXp,
    int? recordedAt,
    int? rulesVersion,
  }) => DailyRankSnapshotModel(
    dayKey: dayKey,
    epicMinSalesCents: epicMinSalesCents ?? this.epicMinSalesCents,
    legendaryMinHeartSkillXp:
        legendaryMinHeartSkillXp ?? this.legendaryMinHeartSkillXp,
    recordedAt: recordedAt ?? this.recordedAt,
    rulesVersion: rulesVersion ?? this.rulesVersion,
  );
}
