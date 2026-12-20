import 'package:hive_ce/hive.dart';
import 'package:life_game/core/constants/constants.dart';

part 'session_model.g.dart';

@HiveType(typeId: HiveTypeIds.session)
class SessionModel {
  const SessionModel({
    required this.id,
    required this.skillId,
    required this.dayKey,
    required this.startedAt,
    required this.endedAt,
    required this.activeSeconds,
    required this.weight,
    required this.skillXp,
    required this.characterXp,
    this.activity,
    this.skillKindKey,
  });

  @HiveField(0)
  final String id;

  @HiveField(1)
  final String skillId;

  @HiveField(9)
  final String dayKey;

  @HiveField(2)
  final String? activity;

  @HiveField(3)
  final int startedAt;

  @HiveField(4)
  final int endedAt;

  @HiveField(5)
  final int activeSeconds;

  @HiveField(6)
  final int weight;

  @HiveField(7)
  final int skillXp;

  @HiveField(8)
  final int characterXp;

  @HiveField(10)
  final String? skillKindKey;
}
