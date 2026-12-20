import 'package:hive_ce/hive.dart';
import 'package:life_game/core/constants/constants.dart';

part 'progress_model.g.dart';

@HiveType(typeId: HiveTypeIds.progress)
class ProgressModel {
  const ProgressModel({
    required this.totalCharacterXp,
    required this.attention,
    required this.lastKnownAt,
  });

  @HiveField(0)
  final int totalCharacterXp;

  @HiveField(1)
  final double attention;


  @HiveField(2)
  final int lastKnownAt;

  ProgressModel copyWith({
    int? totalCharacterXp,
    double? attention,
    int? lastKnownAt,
  }) {
    return ProgressModel(
      totalCharacterXp: totalCharacterXp ?? this.totalCharacterXp,
      attention: attention ?? this.attention,
      lastKnownAt: lastKnownAt ?? this.lastKnownAt,
    );
  }
}
