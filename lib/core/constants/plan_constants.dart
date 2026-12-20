import 'package:life_game/core/constants/economy_config.dart';


abstract final class PlanConstants {
  static const List<String> defaultCategories = [
    'learning',
    'health',
    'career',
    'personal',
  ];

  static const String customCategory = 'custom';
  static const int maxTaskSeriesDays = EconomyConfig.maxTaskSeriesDays;
  static const String goalMasterAchievementKey = 'goal_master';
}
