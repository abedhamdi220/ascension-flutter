import 'package:hive_ce/hive.dart';
import 'package:life_game/core/constants/constants.dart';

part 'characteristic_model.g.dart';

@HiveType(typeId: HiveTypeIds.characteristic)
class CharacteristicModel {
  const CharacteristicModel({
    required this.id,
    required this.professionId,
    required this.name,
    required this.order,
    this.presetKey,
  });

  @HiveField(0)
  final String id;

  @HiveField(1)
  final String professionId;

  @HiveField(2)
  final String? presetKey;

  @HiveField(3)
  final String name;

  @HiveField(4)
  final int order;

  CharacteristicModel copyWith({
    String? name,
    int? order,
    bool clearPresetKey = false,
  }) => CharacteristicModel(
    id: id,
    professionId: professionId,
    presetKey: clearPresetKey ? null : presetKey,
    name: name ?? this.name,
    order: order ?? this.order,
  );
}
