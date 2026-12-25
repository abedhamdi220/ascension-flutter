import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:life_game/core/clock.dart';
import 'package:life_game/core/constants/constants.dart';
import 'package:life_game/core/data/local/business_hive_adapters.dart';
import 'package:life_game/core/data/local/daily_rank_snapshot_hive_adapter.dart';
import 'package:life_game/core/data/local/plan_hive_adapters.dart';
import 'package:life_game/core/data/local/preferences_manager.dart';
import 'package:life_game/core/data/repositories/characteristic_repository.dart';
import 'package:life_game/core/data/repositories/daily_rank_snapshot_repository.dart';
import 'package:life_game/core/data/repositories/goal_repository.dart';
import 'package:life_game/core/data/repositories/points_repository.dart';
import 'package:life_game/core/data/repositories/profession_repository.dart';
import 'package:life_game/core/data/repositories/progress_repository.dart';
import 'package:life_game/core/data/repositories/project_txn_repository.dart';
import 'package:life_game/core/data/repositories/skill_repository.dart';
import 'package:life_game/core/data/repositories/task_repository.dart';
import 'package:life_game/core/enums/day_tier_enum.dart';
import 'package:life_game/core/enums/points_source_enum.dart';
import 'package:life_game/core/enums/skill_kind_enum.dart';
import 'package:life_game/core/models/characteristic_model.dart';
import 'package:life_game/core/models/daily_rank_snapshot_model.dart';
import 'package:life_game/core/models/goal_model.dart';
import 'package:life_game/core/models/points_entry_model.dart';
import 'package:life_game/core/models/profession_model.dart';
import 'package:life_game/core/models/progress_model.dart';
import 'package:life_game/core/models/project_txn_model.dart';
import 'package:life_game/core/models/skill_model.dart';
import 'package:life_game/core/models/task_model.dart';
import 'package:life_game/features/home/presentation/controllers/home_controller.dart';

void main() {
  late Directory tempDirectory;
  late ProgressRepository progressRepository;
  late PointsRepository pointsRepository;
  late SkillRepository skillRepository;
  late ProfessionRepository professionRepository;
  late CharacteristicRepository characteristicRepository;
  late GoalRepository goalRepository;
  late TaskRepository taskRepository;
  late ProjectTxnRepository projectTxnRepository;
  late DailyRankSnapshotRepository snapshotRepository;
  late PreferencesManager preferences;
  late GuardedClock clock;
  late HomeController controller;

  setUp(() async {
    tempDirectory = await Directory.systemTemp.createTemp('life-game-home-');
    Hive.init(tempDirectory.path);
    SharedPreferences.setMockInitialValues({});

    if (!Hive.isAdapterRegistered(HiveTypeIds.progress)) {
      Hive.registerAdapter(ProgressModelAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveTypeIds.pointsEntry)) {
      Hive.registerAdapter(PointsEntryModelAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveTypeIds.skill)) {
      Hive.registerAdapter(SkillModelAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveTypeIds.profession)) {
      Hive.registerAdapter(ProfessionModelAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveTypeIds.characteristic)) {
      Hive.registerAdapter(CharacteristicModelAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveTypeIds.goal)) {
      Hive.registerAdapter(GoalModelAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveTypeIds.task)) {
      Hive.registerAdapter(TaskModelAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveTypeIds.projectTxn)) {
      Hive.registerAdapter(ProjectTxnModelAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveTypeIds.dailyRankSnapshot)) {
      Hive.registerAdapter(DailyRankSnapshotModelAdapter());
    }

    progressRepository = ProgressRepository(
      await Hive.openBox<ProgressModel>(BoxNames.progress),
    );
    pointsRepository = PointsRepository(
      await Hive.openBox<PointsEntryModel>(BoxNames.ledger),
    );
    skillRepository = SkillRepository(
      await Hive.openBox<SkillModel>(BoxNames.skill),
    );
    professionRepository = ProfessionRepository(
      await Hive.openBox<ProfessionModel>(BoxNames.profession),
    );
    characteristicRepository = CharacteristicRepository(
      await Hive.openBox<CharacteristicModel>(BoxNames.characteristic),
    );
    goalRepository = GoalRepository(
      await Hive.openBox<GoalModel>(BoxNames.goal),
    );
    taskRepository = TaskRepository(
      await Hive.openBox<TaskModel>(BoxNames.task),
    );
    projectTxnRepository = ProjectTxnRepository(
      await Hive.openBox<ProjectTxnModel>(BoxNames.projectTxn),
    );
    snapshotRepository = DailyRankSnapshotRepository(
      await Hive.openBox<DailyRankSnapshotModel>(BoxNames.dailyRankSnapshot),
    );
    preferences = await PreferencesManager.create();
    clock = GuardedClock(ManualClock(DateTime(2026, 12, 20, 10)));

    controller = HomeController(
      progressRepository: progressRepository,
      pointsRepository: pointsRepository,
      skillRepository: skillRepository,
      professionRepository: professionRepository,
      characteristicRepository: characteristicRepository,
      goalRepository: goalRepository,
      taskRepository: taskRepository,
      projectTxnRepository: projectTxnRepository,
      preferences: preferences,
      dailyRankSnapshotRepository: snapshotRepository,
      clock: clock,
    );
  });

  tearDown(() async {
    controller.dispose();
    await Future<void>.delayed(Duration.zero);
    await Hive.close();
    await tempDirectory.delete(recursive: true);
  });

  test('starts at Black Iron with 0 XP and persists today snapshot', () async {
    await Future<void>.delayed(Duration.zero);
    expect(controller.dailyCharacterXp, 0);
    expect(controller.dailyTier, DayTierEnum.blackIron);

    final snapshot = snapshotRepository.getByDay('2026-12-20');
    expect(snapshot, isNotNull);
    expect(snapshot!.epicMinSalesCents, 500);
    expect(snapshot.legendaryMinHeartSkillXp, 4);
  });

  test(
    'requires sales and root heart skillXp for Epic and Legendary',
    () async {
      await skillRepository.save(
        SkillModel.fromKind(
          id: 'heart-root',
          kind: SkillKindEnum.foundation,
          systemKey: 'heart',
          name: 'Heart',
          order: 0,
          remainderSeconds: 0,
          customActivities: const [],
          createdAt: 1,
        ),
      );
      await skillRepository.save(
        SkillModel.fromKind(
          id: 'heart-child',
          kind: SkillKindEnum.foundation,
          systemKey: 'heart',
          name: 'Heart Child',
          order: 1,
          remainderSeconds: 0,
          customActivities: const [],
          createdAt: 2,
          parentSkillId: 'heart-root',
        ),
      );
      await pointsRepository.save(
        'xp-child',
        PointsEntryModel.fromSource(
          dayKey: '2026-12-20',
          at: DateTime(2026, 12, 20, 11).millisecondsSinceEpoch,
          source: PointsSourceEnum.skillSession,
          skillId: 'heart-child',
          skillKindKey: SkillKindEnum.foundation.name,
          skillXp: 4,
          characterXp: 26,
          weight: 1,
        ),
      );
      controller.refresh();
      // 26 XP with no sales is capped at Gold.
      expect(controller.dailyTier, DayTierEnum.gold);

      await projectTxnRepository.save(
        const ProjectTxnModel(
          id: 'sale-today',
          projectId: 'project-1',
          typeKey: 'sell',
          amountCents: 500,
          at: 100,
          dayKey: '2026-12-20',
        ),
      );
      controller.refresh();
      // Child heart skillXp does not count toward Legendary -> capped at Epic.
      expect(controller.dailyTier, DayTierEnum.epic);

      await pointsRepository.save(
        'xp-root',
        PointsEntryModel.fromSource(
          dayKey: '2026-12-20',
          at: DateTime(2026, 12, 20, 12).millisecondsSinceEpoch,
          source: PointsSourceEnum.skillSession,
          skillId: 'heart-root',
          skillKindKey: SkillKindEnum.foundation.name,
          skillXp: 4,
          characterXp: 0,
          weight: 1,
        ),
      );
      controller.refresh();
      expect(controller.dailyTier, DayTierEnum.legendary);
    },
  );
}
