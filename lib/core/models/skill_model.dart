import 'package:hive_ce/hive.dart';
import 'package:life_game/core/constants/constants.dart';
import 'package:life_game/core/enums/skill_kind_enum.dart';

part 'skill_model.g.dart';


@HiveType(typeId: HiveTypeIds.skill)
class SkillModel {
  const SkillModel({
    required this.id,
    required this.kindKey,
    required this.name,
    required this.order,
    required this.remainderSeconds,
    required this.customActivities,
    required this.createdAt,
    this.systemKey,
    this.presetKey,
    this.characteristicId,
    this.parentSkillId,
  });

  factory SkillModel.fromKind({
    required String id,
    required SkillKindEnum kind,
    required String name,
    required int order,
    required int remainderSeconds,
    required List<String> customActivities,
    required int createdAt,
    String? systemKey,
    String? presetKey,
    String? characteristicId,
    String? parentSkillId,
  }) => SkillModel(
    id: id,
    kindKey: kind.name,
    name: name,
    order: order,
    remainderSeconds: remainderSeconds,
    customActivities: List.unmodifiable(customActivities),
    createdAt: createdAt,
    systemKey: systemKey,
    presetKey: presetKey,
    characteristicId: characteristicId,
    parentSkillId: parentSkillId,
  );

  @HiveField(0)
  final String id;

  @HiveField(1)
  final String kindKey;

  SkillKindEnum? get kindOrNull {
    for (final value in SkillKindEnum.values) {
      if (value.name == kindKey) return value;
    }
    return null;
  }

  SkillKindEnum get kind =>
      kindOrNull ??
      (throw FormatException('Unknown persisted skill kind: $kindKey'));

  @HiveField(2)
  final String? systemKey;

  @HiveField(3)
  final String? presetKey;

  @HiveField(4)
  final String name;

  @HiveField(5)
  final String? characteristicId;

  @HiveField(6)
  final String? parentSkillId;

  @HiveField(7)
  final int order;

  @HiveField(8)
  final int remainderSeconds;

  @HiveField(9)
  final List<String> customActivities;

  @HiveField(10)
  final int createdAt;

  bool get isFixedFoundation =>
      kind == SkillKindEnum.foundation &&
      systemKey != null &&
      parentSkillId == null;

  SkillModel copyWith({
    String? name,
    String? presetKey,
    bool clearPresetKey = false,
    int? order,
    int? remainderSeconds,
    List<String>? customActivities,
    String? characteristicId,
    String? parentSkillId,
  }) => SkillModel(
    id: id,
    kindKey: kindKey,
    systemKey: systemKey,
    presetKey: clearPresetKey ? null : presetKey ?? this.presetKey,
    name: name ?? this.name,
    characteristicId: characteristicId ?? this.characteristicId,
    parentSkillId: parentSkillId ?? this.parentSkillId,
    order: order ?? this.order,
    remainderSeconds: remainderSeconds ?? this.remainderSeconds,
    customActivities: List.unmodifiable(
      customActivities ?? this.customActivities,
    ),
    createdAt: createdAt,
  );
}
