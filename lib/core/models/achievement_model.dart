import 'package:life_game/core/constants/constants.dart';

class AchievementModel {
  const AchievementModel({required this.key, required this.unlockedAt});

  final String key;

  final int unlockedAt;

  static const int hiveTypeId = HiveTypeIds.achievement;
}
