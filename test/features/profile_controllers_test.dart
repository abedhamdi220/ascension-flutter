import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:hive_ce/hive.dart';
import 'package:life_game/core/clock.dart';
import 'package:life_game/core/constants/constants.dart';
import 'package:life_game/core/data/local/business_hive_adapters.dart';
import 'package:life_game/core/data/local/inventory_hive_adapter.dart';
import 'package:life_game/core/data/local/plan_hive_adapters.dart';
import 'package:life_game/core/data/repositories/achievement_repository.dart';
import 'package:life_game/core/data/repositories/goal_repository.dart';
import 'package:life_game/core/data/repositories/inventory_repository.dart';
import 'package:life_game/core/data/repositories/points_repository.dart';
import 'package:life_game/core/data/repositories/project_repository.dart';
import 'package:life_game/core/data/repositories/session_repository.dart';
import 'package:life_game/core/data/repositories/skill_repository.dart';
import 'package:life_game/core/data/repositories/task_repository.dart';
import 'package:life_game/core/enums/points_source_enum.dart';
import 'package:life_game/core/enums/skill_kind_enum.dart';
import 'package:life_game/core/models/achievement_model.dart';
import 'package:life_game/core/models/goal_model.dart';
import 'package:life_game/core/models/inventory_selection_model.dart';
import 'package:life_game/core/models/points_entry_model.dart';
import 'package:life_game/core/models/project_model.dart';
import 'package:life_game/core/models/session_model.dart';
import 'package:life_game/core/models/skill_model.dart';
import 'package:life_game/core/models/task_model.dart';
import 'package:life_game/features/profile/presentation/controllers/achievement_controller.dart';
import 'package:life_game/features/profile/presentation/controllers/inventory_controller.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  late Directory tempDirectory;
  late Box<PointsEntryModel> pointsBox;
  late Box<SessionModel> sessionsBox;
  late Box<SkillModel> skillsBox;
  late Box<TaskModel> tasksBox;
  late Box<ProjectModel> projectsBox;
  late Box<GoalModel> goalsBox;
  late Box<AchievementModel> achievementsBox;
  late Box<InventorySelectionModel> inventoryBox;
  late PointsRepository pointsRepository;
  late SessionRepository sessionRepository;
  late SkillRepository skillRepository;
  late TaskRepository taskRepository;
  late ProjectRepository projectRepository;
  late GoalRepository goalRepository;
  late AchievementRepository achievementRepository;
  late InventoryRepository inventoryRepository;
  late GuardedClock clock;
  late ManualClock baseClock;

  setUp(() async {
    tempDirectory = await Directory.systemTemp.createTemp('life-game-profile-');
    Hive.init(tempDirectory.path);
    if (!Hive.isAdapterRegistered(HiveTypeIds.pointsEntry)) {
      Hive.registerAdapter(PointsEntryModelAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveTypeIds.session)) {
      Hive.registerAdapter(SessionModelAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveTypeIds.skill)) {
      Hive.registerAdapter(SkillModelAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveTypeIds.task)) {
      Hive.registerAdapter(TaskModelAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveTypeIds.project)) {
      Hive.registerAdapter(ProjectModelAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveTypeIds.goal)) {
      Hive.registerAdapter(GoalModelAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveTypeIds.achievement)) {
      Hive.registerAdapter(AchievementModelAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveTypeIds.inventorySelection)) {
      Hive.registerAdapter(InventorySelectionModelAdapter());
    }

    pointsBox = await Hive.openBox<PointsEntryModel>(BoxNames.ledger);
    sessionsBox = await Hive.openBox<SessionModel>(BoxNames.session);
    skillsBox = await Hive.openBox<SkillModel>(BoxNames.skill);
    tasksBox = await Hive.openBox<TaskModel>(BoxNames.task);
    projectsBox = await Hive.openBox<ProjectModel>(BoxNames.project);
    goalsBox = await Hive.openBox<GoalModel>(BoxNames.goal);
    achievementsBox = await Hive.openBox<AchievementModel>(
      BoxNames.achievement,
    );
    inventoryBox = await Hive.openBox<InventorySelectionModel>(
      BoxNames.inventory,
    );

    pointsRepository = PointsRepository(pointsBox);
    sessionRepository = SessionRepository(sessionsBox);
    skillRepository = SkillRepository(skillsBox);
    taskRepository = TaskRepository(tasksBox);
    projectRepository = ProjectRepository(projectsBox);
    goalRepository = GoalRepository(goalsBox);
    achievementRepository = AchievementRepository(achievementsBox);
    inventoryRepository = InventoryRepository(inventoryBox);
    baseClock = ManualClock(DateTime(2026, 12, 12, 12));
    clock = GuardedClock(baseClock);
  });

  tearDown(() async {
    await Hive.close();
    await tempDirectory.delete(recursive: true);
  });

  test('achievement reconciliation unlocks all six criteria from persisted ledgers', () async {
    final skill = SkillModel.fromKind(
      id: 'skill-1',
      kind: SkillKindEnum.foundation,
      name: 'Muscles',
      order: 0,
      remainderSeconds: 0,
      customActivities: const [],
      createdAt: 1,
    );
    await skillRepository.save(skill);

    // Skill Builder: cumulative skill XP reaches level 10 even after its row is deleted.
    await pointsRepository.save(
      'skill-level',
      PointsEntryModel.fromSource(
        dayKey: '2026-12-12',
        at: 100,
        source: PointsSourceEnum.skillSession,
        skillId: skill.id,
        skillKindKey: SkillKindEnum.foundation.name,
        skillXp: 4500,
        characterXp: 4500,
        weight: 1,
      ),
    );
    for (var i = 0; i < 7; i++) {
      final day = DateTime(2026, 12, 6 + i);
      final dayKey = DayKey.of(day);
      await pointsRepository.save(
        'streak-$i',
        PointsEntryModel.fromSource(
          dayKey: dayKey,
          at: DateTime(2026, 12, 6 + i, 10).millisecondsSinceEpoch + 10,
          source: PointsSourceEnum.skillSession,
          skillId: skill.id,
          skillKindKey: SkillKindEnum.foundation.name,
          skillXp: i == 0 ? 4500 : 1,
          characterXp: 1,
          weight: 1,
        ),
      );
    }
    await sessionRepository.save(
      const SessionModel(
        id: 'session-1',
        skillId: 'skill-1',
        dayKey: '2026-12-12',
        startedAt: 100,
        endedAt: 6100100,
        activeSeconds: 6000,
        weight: 1,
        skillXp: 10,
        characterXp: 10,
        skillKindKey: 'foundation',
      ),
    );
    await taskRepository.insertAll([
      const TaskModel(
        id: 'done-task',
        goalId: 'goal-1',
        title: 'Done',
        dayKey: '2026-12-12',
        done: true,
        repeatDaily: false,
        doneAt: 10,
      ),
    ]);
    await projectRepository.save(
      const ProjectModel(
        id: 'project-1',
        name: 'First',
        typeKey: 'commercial',
        description: '',
        initialBudgetCents: 0,
        createdAt: 10,
      ),
    );
    await goalRepository.insert(
      const GoalModel(
        id: 'goal-1',
        name: 'Goal',
        description: '',
        startDay: '2026-12-10',
        endDay: '2026-12-12',
        category: 'career',
        priorityKey: 'high',
        createdAt: 1,
        completedAt: 20,
      ),
    );

    final controller = AchievementController(
      achievementRepository: achievementRepository,
      pointsRepository: pointsRepository,
      sessionRepository: sessionRepository,
      skillRepository: skillRepository,
      taskRepository: taskRepository,
      projectRepository: projectRepository,
      goalRepository: goalRepository,
      clock: clock,
    );
    await controller.ready;

    expect(controller.unlockedCount, 6);
    expect(controller.streak.current, 7);
    expect(controller.streak.best, 7);
    final firstUnlock = achievementRepository
        .getByKey('first_step')!
        .unlockedAt;

    await skillRepository.delete(skill.id);
    await controller.refresh();
    expect(
      achievementRepository.getByKey('skill_builder')?.unlockedAt,
      isNotNull,
    );
    expect(
      achievementRepository.getByKey('first_step')?.unlockedAt,
      firstUnlock,
    );
    controller.dispose();
  });

  test(
    'achievement streak refresh reflects a new local day and keeps the best',
    () async {
      for (var i = 0; i < 6; i++) {
        final day = DateTime(2026, 12, 6 + i);
        await pointsRepository.save(
          'streak-day-$i',
          PointsEntryModel.fromSource(
            dayKey: DayKey.of(day),
            at: DateTime(2026, 12, 6 + i, 10).millisecondsSinceEpoch + 100,
            source: PointsSourceEnum.skillSession,
            skillId: 'skill-1',
            skillKindKey: SkillKindEnum.foundation.name,
            skillXp: 1,
            characterXp: 1,
            weight: 1,
          ),
        );
      }

      final controller = AchievementController(
        achievementRepository: achievementRepository,
        pointsRepository: pointsRepository,
        sessionRepository: sessionRepository,
        skillRepository: skillRepository,
        taskRepository: taskRepository,
        projectRepository: projectRepository,
        goalRepository: goalRepository,
        clock: clock,
      );
      await controller.ready;

      // Dec 12 is the one allowed missed day after six active days.
      expect(controller.streak.current, 6);
      expect(controller.streak.best, 6);
      expect(controller.nextStreakMilestone, 7);
      expect(controller.streakMilestoneProgress, closeTo(6 / 7, 1e-9));

      baseClock.advance(const Duration(days: 1));
      await controller.refresh();
      // Dec 12 and Dec 13 are now two consecutive missed days.
      expect(controller.streak.current, 0);
      expect(controller.streak.best, 6);
      controller.dispose();
    },
  );

  test(
    'achievement streak refreshes when the app resumes on a new local day',
    () async {
      await pointsRepository.save(
        'streak-resume-day',
        PointsEntryModel.fromSource(
          dayKey: '2026-12-12',
          at: DateTime(2026, 12, 12, 10).millisecondsSinceEpoch,
          source: PointsSourceEnum.skillSession,
          skillId: 'resume-skill',
          skillKindKey: SkillKindEnum.foundation.name,
          skillXp: 1,
          characterXp: 1,
          weight: 1,
        ),
      );

      final controller = AchievementController(
        achievementRepository: achievementRepository,
        pointsRepository: pointsRepository,
        sessionRepository: sessionRepository,
        skillRepository: skillRepository,
        taskRepository: taskRepository,
        projectRepository: projectRepository,
        goalRepository: goalRepository,
        clock: clock,
      );
      addTearDown(controller.dispose);
      await controller.ready;
      expect(controller.streak.current, 1);

      baseClock.set(DateTime(2026, 12, 14, 12));
      binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);

      // The lifecycle observer queues its reconciliation. A subsequent refresh
      // is serialized behind that work and gives the test an awaitable flush.
      await controller.refresh();

      expect(controller.streak.current, 0);
      expect(controller.streak.best, 1);
    },
  );

  test(
    'inventory serializes the first user choice after default initialization',
    () async {
      await pointsRepository.save(
        'level-11-for-title',
        PointsEntryModel.fromSource(
          dayKey: '2026-12-12',
          at: 100,
          source: PointsSourceEnum.skillSession,
          skillId: 'skill-title',
          skillKindKey: SkillKindEnum.foundation.name,
          skillXp: 10000,
          characterXp: 10000,
          weight: 1,
        ),
      );

      final controller = InventoryController(
        inventoryRepository: inventoryRepository,
        achievementRepository: achievementRepository,
        pointsRepository: pointsRepository,
      );
      final selection = controller.selectTitle('apprentice');
      await Future.wait<void>([controller.ready, selection]);

      expect(inventoryRepository.selectionFor('title')?.itemKey, 'apprentice');
      expect(controller.selectedTitle, 'apprentice');
      expect(inventoryRepository.selectionFor('title')?.isUserSelected, isTrue);
      controller.dispose();
    },
  );

  test('automatic title advances with the character piece but manual choice is preserved', () async {
    final controller = InventoryController(
      inventoryRepository: inventoryRepository,
      achievementRepository: achievementRepository,
      pointsRepository: pointsRepository,
    );
    await controller.ready;
    expect(controller.selectedTitle, 'apprentice');
    expect(inventoryRepository.selectionFor('title')?.isUserSelected, isFalse);

    await pointsRepository.save(
      'advance-to-knight',
      PointsEntryModel.fromSource(
        dayKey: '2026-12-12',
        at: 200,
        source: PointsSourceEnum.skillSession,
        skillId: 'skill-title',
        skillKindKey: SkillKindEnum.foundation.name,
        skillXp: 10000,
        characterXp: 10000,
        weight: 1,
      ),
    );
    await controller.refresh();
    expect(controller.level, 11);
    expect(controller.selectedTitle, 'rising_knight');
    expect(inventoryRepository.selectionFor('title')?.isUserSelected, isFalse);

    // The user may deliberately keep an older unlocked title. Future piece
    // unlocks must not overwrite that explicit choice.
    await controller.selectTitle('apprentice');
    expect(controller.hasUserSelectedTitle, isTrue);
    await pointsRepository.save(
      'advance-to-bishop',
      PointsEntryModel.fromSource(
        dayKey: '2026-12-12',
        at: 300,
        source: PointsSourceEnum.skillSession,
        skillId: 'skill-title',
        skillKindKey: SkillKindEnum.foundation.name,
        skillXp: 10000,
        characterXp: 10000,
        weight: 1,
      ),
    );
    await controller.refresh();
    expect(controller.level, 21);
    expect(controller.selectedTitle, 'apprentice');
    expect(inventoryRepository.selectionFor('title')?.isUserSelected, isTrue);
    controller.dispose();
  });

  test(
    'unavailable persisted skin safely falls back to bundled Classic Gold',
    () async {
      await pointsRepository.save(
        'skin-unlock-level-11',
        PointsEntryModel.fromSource(
          dayKey: '2026-12-12',
          at: 100,
          source: PointsSourceEnum.skillSession,
          skillId: 'skin-skill',
          skillKindKey: SkillKindEnum.foundation.name,
          skillXp: 10000,
          characterXp: 10000,
          weight: 1,
        ),
      );
      await inventoryRepository.saveSelection(
        slot: 'skin',
        itemKey: 'platinum',
        isUserSelected: true,
      );

      final controller = InventoryController(
        inventoryRepository: inventoryRepository,
        achievementRepository: achievementRepository,
        pointsRepository: pointsRepository,
      );
      await controller.ready;

      expect(controller.selectedSkin, 'classic_gold');
      expect(inventoryRepository.selectionFor('skin')?.itemKey, 'classic_gold');
      expect(inventoryRepository.selectionFor('skin')?.isUserSelected, isFalse);
      controller.dispose();
    },
  );

  test('inventory computes unlocks and persists only selections', () async {
    await pointsRepository.save(
      'level-11',
      PointsEntryModel.fromSource(
        dayKey: '2026-12-12',
        at: 100,
        source: PointsSourceEnum.skillSession,
        skillId: 'skill-1',
        skillKindKey: SkillKindEnum.foundation.name,
        skillXp: 10000,
        characterXp: 10000,
        weight: 1,
      ),
    );
    await achievementRepository.unlockIfAbsent(
      key: 'first_step',
      unlockedAt: 100,
    );

    final controller = InventoryController(
      inventoryRepository: inventoryRepository,
      achievementRepository: achievementRepository,
      pointsRepository: pointsRepository,
    );
    await controller.ready;

    expect(controller.level, 11);
    expect(controller.selectedSkin, 'classic_gold');
    expect(controller.selectedTitle, 'rising_knight');
    expect(inventoryRepository.selectionFor('title')?.isUserSelected, isFalse);
    expect(controller.unlockedCount, 5);
    final classicGold = controller.skinItems.singleWhere(
      (item) => item.item.key == 'classic_gold',
    );
    final platinum = controller.skinItems.singleWhere(
      (item) => item.item.key == 'platinum',
    );
    expect(classicGold.canSelect, isTrue);
    expect(platinum.isUnlocked, isTrue);
    expect(platinum.canSelect, isFalse);
    await expectLater(
      controller.selectSkin('platinum'),
      throwsStateError,
      reason: 'Platinum is unlocked by level but its visual assets are not present yet.',
    );
    await controller.selectTitle('rising_knight');
    expect(inventoryRepository.selectionFor('title')?.itemKey, 'rising_knight');
    expect(inventoryBox.length, 2);
    controller.dispose();
  });
}
