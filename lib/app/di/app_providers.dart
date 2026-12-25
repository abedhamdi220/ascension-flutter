import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import 'package:life_game/app/bootstrap/app_dependencies.dart';
import 'package:life_game/core/clock.dart';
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
import 'package:life_game/core/services/session_service.dart';
import 'package:life_game/core/services/eye_break_notification_service.dart';
import 'package:life_game/core/services/session_notification_service.dart';
import 'package:life_game/core/services/home_widget_service.dart';
import 'package:life_game/core/services/screen_time_tracker.dart';
import 'package:life_game/core/services/overlay_queue.dart';
import 'package:life_game/core/theme/app_theme_controller.dart';
import 'package:life_game/features/focus/presentation/controllers/focus_controller.dart';
import 'package:life_game/features/foundation/presentation/controllers/foundation_controller.dart';
import 'package:life_game/features/home/presentation/controllers/home_controller.dart';
import 'package:life_game/features/onboarding/presentation/controllers/profile_controller.dart';
import 'package:life_game/features/profession/presentation/controllers/profession_controller.dart';
import 'package:life_game/features/settings/presentation/controllers/settings_controller.dart';
import 'package:life_game/features/business/presentation/controllers/business_controller.dart';
import 'package:life_game/features/plan/presentation/controllers/plan_controller.dart';
import 'package:life_game/features/report/presentation/controllers/report_controller.dart';
import 'package:life_game/features/profile/presentation/controllers/achievement_controller.dart';
import 'package:life_game/features/profile/presentation/controllers/inventory_controller.dart';
import 'package:life_game/features/profile/presentation/controllers/statistics_controller.dart';

class AppProviders extends StatelessWidget {
  const AppProviders({
    required this.dependencies,
    required this.child,
    super.key,
  });

  final AppDependencies dependencies;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final deps = dependencies;

    return MultiProvider(
      providers: [
        Provider<PreferencesManager>.value(value: deps.preferences),
        ChangeNotifierProvider<AppThemeController>.value(
          value: deps.themeController,
        ),
        Provider<GuardedClock>.value(value: deps.clock),
        Provider<IdGenerator>.value(value: deps.idGenerator),

        Provider<ProfileRepository>.value(value: deps.profileRepository),
        Provider<ProgressRepository>.value(value: deps.progressRepository),
        Provider<AttentionRepository>.value(value: deps.attentionRepository),
        Provider<PointsRepository>.value(value: deps.pointsRepository),
        Provider<SpendItemRepository>.value(value: deps.spendItemRepository),
        Provider<SkillRepository>.value(value: deps.skillRepository),
        Provider<ProfessionRepository>.value(value: deps.professionRepository),
        Provider<CharacteristicRepository>.value(
          value: deps.characteristicRepository,
        ),
        Provider<SessionRepository>.value(value: deps.sessionRepository),
        Provider<ProjectRepository>.value(value: deps.projectRepository),
        Provider<ProjectTxnRepository>.value(value: deps.projectTxnRepository),
        Provider<GoalRepository>.value(value: deps.goalRepository),
        Provider<TaskRepository>.value(value: deps.taskRepository),
        Provider<AchievementRepository>.value(
          value: deps.achievementRepository,
        ),
        Provider<InventoryRepository>.value(value: deps.inventoryRepository),
        Provider<DailyRankSnapshotRepository>.value(
          value: deps.dailyRankSnapshotRepository,
        ),

        Provider<PointsService>.value(value: deps.pointsService),
        Provider<AttentionService>.value(value: deps.attentionService),
        ChangeNotifierProvider<SessionService>.value(
          value: deps.sessionService,
        ),
        Provider<OverlayQueue>(
          create: (_) => OverlayQueue(),
          dispose: (_, queue) => queue.dispose(),
        ),
        Provider<EyeBreakNotificationService>(
          create: (_) => const EyeBreakNotificationService(),
        ),
        Provider<SessionNotificationService>(
          create: (_) => const SessionNotificationService(),
        ),
        Provider<HomeWidgetService>(
          create: (_) => HomeWidgetService(),
          dispose: (_, service) => service.dispose(),
        ),
        Provider<ScreenTimeTracker>(
          create: (context) => ScreenTimeTracker(
            preferences: deps.preferences,
            overlayVisibility: context.read<OverlayQueue>().visibility,
            notificationService: context.read<EyeBreakNotificationService>(),
          ),
          dispose: (_, tracker) => tracker.dispose(),
        ),
        ChangeNotifierProvider<FocusController>(
          create: (context) => FocusController(
            attentionService: context.read<AttentionService>(),
            attentionRepository: context.read<AttentionRepository>(),
            progressRepository: context.read<ProgressRepository>(),
            spendItemRepository: context.read<SpendItemRepository>(),
            preferences: context.read<PreferencesManager>(),
            clock: context.read<GuardedClock>(),
            idGenerator: context.read<IdGenerator>(),
            sessionNotifications: context.read<SessionNotificationService>(),
          ),
        ),

        ChangeNotifierProvider<ProfileController>(
          create: (context) => ProfileController(
            repository: context.read<ProfileRepository>(),
            clock: context.read<GuardedClock>(),
          ),
        ),
        ChangeNotifierProvider<SettingsController>(
          create: (context) => SettingsController(
            preferences: context.read<PreferencesManager>(),
            spendRepository: context.read<SpendItemRepository>(),
            skillRepository: context.read<SkillRepository>(),
            idGenerator: context.read<IdGenerator>(),
            dailyRankSnapshotRepository: context
                .read<DailyRankSnapshotRepository>(),
            clock: context.read<GuardedClock>(),
            notificationService: context.read<EyeBreakNotificationService>(),
            screenTimeTracker: context.read<ScreenTimeTracker>(),
            sessionNotificationService: context
                .read<SessionNotificationService>(),
          ),
        ),
        ChangeNotifierProvider<HomeController>(
          create: (context) => HomeController(
            progressRepository: context.read<ProgressRepository>(),
            pointsRepository: context.read<PointsRepository>(),
            skillRepository: context.read<SkillRepository>(),
            professionRepository: context.read<ProfessionRepository>(),
            characteristicRepository: context.read<CharacteristicRepository>(),
            goalRepository: context.read<GoalRepository>(),
            taskRepository: context.read<TaskRepository>(),
            projectTxnRepository: context.read<ProjectTxnRepository>(),
            preferences: context.read<PreferencesManager>(),
            dailyRankSnapshotRepository: context
                .read<DailyRankSnapshotRepository>(),
            clock: context.read<GuardedClock>(),
          ),
        ),
        ChangeNotifierProvider<FoundationController>(
          create: (context) => FoundationController(
            skillRepository: context.read<SkillRepository>(),
            pointsRepository: context.read<PointsRepository>(),
            pointsService: context.read<PointsService>(),
            sessionGuard: context.read<SessionService>(),
            idGenerator: context.read<IdGenerator>(),
            clock: context.read<GuardedClock>(),
          ),
        ),
        ChangeNotifierProvider<ProfessionController>(
          create: (context) => ProfessionController(
            professionRepository: context.read<ProfessionRepository>(),
            characteristicRepository: context.read<CharacteristicRepository>(),
            skillRepository: context.read<SkillRepository>(),
            pointsRepository: context.read<PointsRepository>(),
            sessionGuard: context.read<SessionService>(),
            idGenerator: context.read<IdGenerator>(),
            clock: context.read<GuardedClock>(),
          ),
        ),
        ChangeNotifierProvider<PlanController>(
          lazy: false,
          create: (context) => PlanController(
            goalRepository: context.read<GoalRepository>(),
            taskRepository: context.read<TaskRepository>(),
            achievementRepository: context.read<AchievementRepository>(),
            idGenerator: context.read<IdGenerator>(),
            clock: context.read<GuardedClock>(),
          ),
        ),
        ChangeNotifierProvider<BusinessController>(
          create: (context) => BusinessController(
            projectRepository: context.read<ProjectRepository>(),
            transactionRepository: context.read<ProjectTxnRepository>(),
            idGenerator: context.read<IdGenerator>(),
            clock: context.read<GuardedClock>(),
          ),
        ),
        ChangeNotifierProvider<ReportController>(
          create: (context) => ReportController(
            pointsRepository: context.read<PointsRepository>(),
            attentionRepository: context.read<AttentionRepository>(),
            projectTxnRepository: context.read<ProjectTxnRepository>(),
            goalRepository: context.read<GoalRepository>(),
            skillRepository: context.read<SkillRepository>(),
            preferences: context.read<PreferencesManager>(),
            clock: context.read<GuardedClock>(),
            snapshotRepository: context.read<DailyRankSnapshotRepository>(),
          ),
        ),
        ChangeNotifierProvider<AchievementController>(
          lazy: false,
          create: (context) => AchievementController(
            achievementRepository: context.read<AchievementRepository>(),
            pointsRepository: context.read<PointsRepository>(),
            sessionRepository: context.read<SessionRepository>(),
            skillRepository: context.read<SkillRepository>(),
            taskRepository: context.read<TaskRepository>(),
            projectRepository: context.read<ProjectRepository>(),
            goalRepository: context.read<GoalRepository>(),
            clock: context.read<GuardedClock>(),
          ),
        ),
        ChangeNotifierProvider<InventoryController>(
          lazy: false,
          create: (context) => InventoryController(
            inventoryRepository: context.read<InventoryRepository>(),
            achievementRepository: context.read<AchievementRepository>(),
            pointsRepository: context.read<PointsRepository>(),
          ),
        ),
        ChangeNotifierProvider<StatisticsController>(
          create: (context) => StatisticsController(
            sessionRepository: context.read<SessionRepository>(),
            pointsRepository: context.read<PointsRepository>(),
            projectTxnRepository: context.read<ProjectTxnRepository>(),
            goalRepository: context.read<GoalRepository>(),
            skillRepository: context.read<SkillRepository>(),
            clock: context.read<GuardedClock>(),
          ),
        ),
      ],
      child: child,
    );
  }
}
