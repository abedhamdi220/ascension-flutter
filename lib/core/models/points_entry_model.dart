import 'package:hive_ce/hive.dart';
import 'package:life_game/core/constants/constants.dart';
import 'package:life_game/core/enums/points_source_enum.dart';
import 'package:life_game/core/enums/skill_kind_enum.dart';

part 'points_entry_model.g.dart';

@HiveType(typeId: HiveTypeIds.pointsEntry)
class PointsEntryModel {
  const PointsEntryModel({
    required this.dayKey,
    required this.at,
    required this.sourceKey,
    required this.skillXp,
    required this.characterXp,
    required this.weight,
    this.skillId,
    this.skillKindKey,
  });

  factory PointsEntryModel.fromSource({
    required String dayKey,
    required int at,
    required PointsSourceEnum source,
    required int skillXp,
    required int characterXp,
    required int weight,
    String? skillId,
    String? skillKindKey,
  }) => PointsEntryModel(
    dayKey: dayKey,
    at: at,
    sourceKey: source.name,
    skillXp: skillXp,
    characterXp: characterXp,
    weight: weight,
    skillId: skillId,
    skillKindKey: skillKindKey,
  );

  @HiveField(0)
  final String dayKey;

  @HiveField(1)
  final int at;

  @HiveField(2)
  final String sourceKey;

  PointsSourceEnum? get sourceOrNull {
    for (final value in PointsSourceEnum.values) {
      if (value.name == sourceKey) return value;
    }
    return null;
  }

  PointsSourceEnum get source =>
      sourceOrNull ??
      (throw FormatException('Unknown persisted points source: $sourceKey'));

  @HiveField(3)
  final String? skillId;

  @HiveField(4)
  final int skillXp;

  @HiveField(5)
  final int characterXp;

  @HiveField(6)
  final int weight;

  @HiveField(7)
  final String? skillKindKey;

  SkillKindEnum? get skillKindOrNull {
    for (final value in SkillKindEnum.values) {
      if (value.name == skillKindKey) return value;
    }
    return null;
  }
}
