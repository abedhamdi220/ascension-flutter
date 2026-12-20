import 'package:life_game/core/assets/app_assets.dart';

class AchievementDefinition {
  const AchievementDefinition({
    required this.key,
    required this.name,
    required this.description,
    required this.medalAsset,
  });

  final String key;
  final String name;
  final String description;
  final String medalAsset;
}

abstract final class AchievementCatalog {
  static const List<AchievementDefinition> all = [
    AchievementDefinition(
      key: 'first_step',
      name: 'First Step',
      description: 'Complete your first task or skill session.',
      medalAsset: AppAssets.medalGold,
    ),
    AchievementDefinition(
      key: 'focus_master',
      name: 'Focus Master',
      description: 'Accumulate 100 minutes of skill sessions.',
      medalAsset: AppAssets.medalSilver,
    ),
    AchievementDefinition(
      key: 'skill_builder',
      name: 'Skill Builder',
      description: 'Reach Level 10 in any skill.',
      medalAsset: AppAssets.medalBronze,
    ),
    AchievementDefinition(
      key: 'entrepreneur',
      name: 'Entrepreneur',
      description: 'Create your first business project.',
      medalAsset: AppAssets.medalEmerald,
    ),
    AchievementDefinition(
      key: 'consistency',
      name: 'Consistency',
      description: 'Build a 7-day streak.',
      medalAsset: AppAssets.medalAmethyst,
    ),
    AchievementDefinition(
      key: 'goal_master',
      name: 'Goal Master',
      description: 'Complete your first goal.',
      medalAsset: AppAssets.medalEbony,
    ),
  ];

  static const int count = 6;
}
