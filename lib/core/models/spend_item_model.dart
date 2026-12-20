import 'package:hive_ce/hive.dart';
import 'package:life_game/core/constants/constants.dart';

part 'spend_item_model.g.dart';

@HiveType(typeId: HiveTypeIds.spendItem)
class SpendItemModel {
  const SpendItemModel({
    required this.id,
    required this.name,
    required this.lossPer10Min,
    required this.archived,
    required this.order,
    this.presetKey,
  });

  @HiveField(0)
  final String id;

  @HiveField(1)
  final String? presetKey;

  @HiveField(2)
  final String name;

  @HiveField(3)
  final int lossPer10Min;

  @HiveField(4)
  final bool archived;

  @HiveField(5)
  final int order;

  SpendItemModel copyWith({
    String? name,
    int? lossPer10Min,
    bool? archived,
    int? order,
  }) {
    return SpendItemModel(
      id: id,
      presetKey: presetKey,
      name: name ?? this.name,
      lossPer10Min: lossPer10Min ?? this.lossPer10Min,
      archived: archived ?? this.archived,
      order: order ?? this.order,
    );
  }
}
