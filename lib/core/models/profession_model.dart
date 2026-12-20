import 'package:hive_ce/hive.dart';
import 'package:life_game/core/constants/constants.dart';

part 'profession_model.g.dart';

@HiveType(typeId: HiveTypeIds.profession)
class ProfessionModel {
  const ProfessionModel({
    required this.id,
    required this.name,
    required this.createdAt,
    this.presetKey,
    this.presetTreeInitialized = false,
  });

  @HiveField(0)
  final String id;

  @HiveField(1)
  final String? presetKey;

  @HiveField(2)
  final String name;

  @HiveField(3)
  final int createdAt;


  @HiveField(4)
  final bool presetTreeInitialized;

  ProfessionModel copyWith({
    String? name,
    bool clearPresetKey = false,
    bool? presetTreeInitialized,
  }) => ProfessionModel(
    id: id,
    presetKey: clearPresetKey ? null : presetKey,
    name: name ?? this.name,
    createdAt: createdAt,
    presetTreeInitialized: presetTreeInitialized ?? this.presetTreeInitialized,
  );
}
