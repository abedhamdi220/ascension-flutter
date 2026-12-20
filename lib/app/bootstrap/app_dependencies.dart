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
import 'package:life_game/core/theme/app_theme_controller.dart';


class AppDependencies {
  const AppDependencies({
    required this.preferences,
    required this.themeController,
    required this.clock,
    required this.idGenerator,
    required this.profileRepository,
    required this.progressRepository,
    required this.attentionRepository,
    required this.pointsRepository,
    required this.spendItemRepository,
    required this.skillRepository,
    required this.professionRepository,
    required this.characteristicRepository,
    required this.sessionRepository,
    required this.projectRepository,
    required this.projectTxnRepository,
    required this.goalRepository,
    required this.taskRepository,
    required this.achievementRepository,
    required this.inventoryRepository,
    required this.dailyRankSnapshotRepository,
    required this.pointsService,
    required this.attentionService,
    required this.sessionService,
  });

  final PreferencesManager preferences;
  final AppThemeController themeController;
  final GuardedClock clock;
  final IdGenerator idGenerator;

  final ProfileRepository profileRepository;
  final ProgressRepository progressRepository;
  final AttentionRepository attentionRepository;
  final PointsRepository pointsRepository;
  final SpendItemRepository spendItemRepository;
  final SkillRepository skillRepository;
  final ProfessionRepository professionRepository;
  final CharacteristicRepository characteristicRepository;
  final SessionRepository sessionRepository;
  final ProjectRepository projectRepository;
  final ProjectTxnRepository projectTxnRepository;
  final GoalRepository goalRepository;
  final TaskRepository taskRepository;
  final AchievementRepository achievementRepository;
  final InventoryRepository inventoryRepository;
  final DailyRankSnapshotRepository dailyRankSnapshotRepository;

  final PointsService pointsService;
  final AttentionService attentionService;
  final SessionService sessionService;
}
