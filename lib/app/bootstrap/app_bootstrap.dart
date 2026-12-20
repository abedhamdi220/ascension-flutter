import 'dart:developer' as developer;

import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:life_game/app/bootstrap/app_dependencies.dart';
import 'package:life_game/core/clock.dart';
import 'package:life_game/core/constants/constants.dart';
import 'package:life_game/core/data/local/hive_service.dart';
import 'package:life_game/core/data/local/preferences_manager.dart';
import 'package:life_game/core/data/repositories/attention_repository.dart';
import 'package:life_game/core/data/repositories/goal_repository.dart';
import 'package:life_game/core/data/repositories/task_repository.dart';
import 'package:life_game/core/data/repositories/achievement_repository.dart';
import 'package:life_game/core/data/repositories/inventory_repository.dart';
import 'package:life_game/core/data/repositories/daily_rank_snapshot_repository.dart';
import 'package:life_game/core/data/repositories/characteristic_repository.dart';
import 'package:life_game/core/data/repositories/points_repository.dart';
import 'package:life_game/core/data/repositories/profession_repository.dart';
import 'package:life_game/core/data/repositories/profile_repository.dart';
import 'package:life_game/core/data/repositories/progress_repository.dart';
import 'package:life_game/core/data/repositories/project_repository.dart';
import 'package:life_game/core/data/repositories/project_txn_repository.dart';
import 'package:life_game/core/data/repositories/session_repository.dart';
import 'package:life_game/core/data/repositories/skill_repository.dart';
import 'package:life_game/core/data/repositories/spend_item_repository.dart';
import 'package:life_game/core/id_generator.dart';
import 'package:life_game/core/services/attention_service.dart';
import 'package:life_game/core/services/points_service.dart';
import 'package:life_game/core/services/schema_migration_service.dart';
import 'package:life_game/core/services/seed_service.dart';
import 'package:life_game/core/services/session_service.dart';
import 'package:life_game/core/theme/app_theme_controller.dart';


class AppBootstrap {
  const AppBootstrap._();

  static Future<AppDependencies> initialize() async {
    await _traceStartupStep('HiveService.init', () => HiveService.init());

    final preferences = await _traceStartupStep(
      'PreferencesManager.create',
      PreferencesManager.create,
    );
    await _traceStartupStep(
      'SchemaMigrationService.run',
      () => SchemaMigrationService(preferences).run(),
    );

    final clock = GuardedClock(const SystemClock());
    final idGenerator = IdGenerator(clock: clock);

    final profileRepository = ProfileRepository(
      HiveService.box(BoxNames.profile),
    );
    final progressRepository = ProgressRepository(
      HiveService.box(BoxNames.progress),
    );
    final pointsRepository = PointsRepository(HiveService.box(BoxNames.ledger));
    final attentionRepository = AttentionRepository(
      HiveService.box(BoxNames.attentionLog),
    );
    final spendItemRepository = SpendItemRepository(
      HiveService.box(BoxNames.spendItem),
    );
    final skillRepository = SkillRepository(HiveService.box(BoxNames.skill));
    final professionRepository = ProfessionRepository(
      HiveService.box(BoxNames.profession),
    );
    final characteristicRepository = CharacteristicRepository(
      HiveService.box(BoxNames.characteristic),
    );
    final sessionRepository = SessionRepository(
      HiveService.box(BoxNames.session),
    );
    final projectRepository = ProjectRepository(
      HiveService.box(BoxNames.project),
    );
    final projectTxnRepository = ProjectTxnRepository(
      HiveService.box(BoxNames.projectTxn),
    );
    final goalRepository = GoalRepository(HiveService.box(BoxNames.goal));
    final taskRepository = TaskRepository(HiveService.box(BoxNames.task));
    final achievementRepository = AchievementRepository(
      HiveService.box(BoxNames.achievement),
    );
    final inventoryRepository = InventoryRepository(
      HiveService.box(BoxNames.inventory),
    );
    final dailyRankSnapshotRepository = DailyRankSnapshotRepository(
      HiveService.box(BoxNames.dailyRankSnapshot),
    );

    await _traceStartupStep(
      'SpendItemRepository.seedDefaults',
      () => spendItemRepository.seedDefaults(idGenerator),
    );

    final pointsService = PointsService(
      progressRepository: progressRepository,
      pointsRepository: pointsRepository,
      clock: clock,
    );

    await _traceStartupStep(
      'SeedService.run',
      () => SeedService(
        progressRepository: progressRepository,
        skillRepository: skillRepository,
        professionRepository: professionRepository,
        characteristicRepository: characteristicRepository,
        pointsRepository: pointsRepository,
        pointsService: pointsService,
        clock: clock,
        idGenerator: idGenerator,
      ).run(),
    );

    final attentionService = AttentionService(
      progressRepository: progressRepository,
      attentionRepository: attentionRepository,
      preferences: preferences,
      clock: clock,
      idGenerator: idGenerator,
    );
    await _traceStartupStep(
      'AttentionService.restoreFromLog',
      attentionService.restoreFromLog,
    );
    await _traceStartupStep(
      'AttentionService.applyDailyDecayIfDue',
      attentionService.applyDailyDecayIfDue,
    );

    final sessionService = SessionService(
      preferences: preferences,
      skillRepository: skillRepository,
      sessionRepository: sessionRepository,
      pointsRepository: pointsRepository,
      pointsService: pointsService,
      attentionService: attentionService,
      clock: clock,
      idGenerator: idGenerator,
    );

    final themeController = AppThemeController(preferences: preferences);

    return AppDependencies(
      preferences: preferences,
      themeController: themeController,
      clock: clock,
      idGenerator: idGenerator,
      profileRepository: profileRepository,
      progressRepository: progressRepository,
      attentionRepository: attentionRepository,
      pointsRepository: pointsRepository,
      spendItemRepository: spendItemRepository,
      skillRepository: skillRepository,
      professionRepository: professionRepository,
      characteristicRepository: characteristicRepository,
      sessionRepository: sessionRepository,
      projectRepository: projectRepository,
      projectTxnRepository: projectTxnRepository,
      goalRepository: goalRepository,
      taskRepository: taskRepository,
      achievementRepository: achievementRepository,
      inventoryRepository: inventoryRepository,
      dailyRankSnapshotRepository: dailyRankSnapshotRepository,
      pointsService: pointsService,
      attentionService: attentionService,
      sessionService: sessionService,
    );
  }

  static Future<T> _traceStartupStep<T>(
    String name,
    Future<T> Function() operation,
  ) async {
    final timelineTask = kReleaseMode ? null : developer.TimelineTask();
    timelineTask?.start('LifeGame.Startup.$name');
    try {
      return await operation();
    } finally {
      timelineTask?.finish();
    }
  }
}
