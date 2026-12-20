import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:life_game/core/clock.dart';
import 'package:life_game/core/constants/constants.dart';
import 'package:life_game/core/data/local/plan_hive_adapters.dart';
import 'package:life_game/core/data/repositories/achievement_repository.dart';
import 'package:life_game/core/data/repositories/goal_repository.dart';
import 'package:life_game/core/data/repositories/task_repository.dart';
import 'package:life_game/core/enums/priority_enum.dart';
import 'package:life_game/core/id_generator.dart';
import 'package:life_game/core/models/achievement_model.dart';
import 'package:life_game/core/models/goal_model.dart';
import 'package:life_game/core/models/task_model.dart';
import 'package:life_game/features/plan/presentation/controllers/plan_controller.dart';

void main() {
  late Directory tempDirectory;
  late Box<GoalModel> goalBox;
  late Box<TaskModel> taskBox;
  late Box<AchievementModel> achievementBox;
  late _FaultInjectingGoalRepository goalRepository;
  late _FaultInjectingTaskRepository taskRepository;
  late AchievementRepository achievementRepository;
  late PlanController controller;
  late GuardedClock clock;
  late ManualClock manualClock;

  setUp(() async {
    tempDirectory = await Directory.systemTemp.createTemp('life-game-plan-');
    Hive.init(tempDirectory.path);

    if (!Hive.isAdapterRegistered(HiveTypeIds.goal)) {
      Hive.registerAdapter(GoalModelAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveTypeIds.task)) {
      Hive.registerAdapter(TaskModelAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveTypeIds.achievement)) {
      Hive.registerAdapter(AchievementModelAdapter());
    }

    goalBox = await Hive.openBox<GoalModel>(BoxNames.goal);
    taskBox = await Hive.openBox<TaskModel>(BoxNames.task);
    achievementBox = await Hive.openBox<AchievementModel>(BoxNames.achievement);

    goalRepository = _FaultInjectingGoalRepository(goalBox);
    taskRepository = _FaultInjectingTaskRepository(taskBox);
    achievementRepository = AchievementRepository(achievementBox);
    manualClock = ManualClock(DateTime(2026, 12, 10, 12));
    clock = GuardedClock(manualClock);

    controller = PlanController(
      goalRepository: goalRepository,
      taskRepository: taskRepository,
      achievementRepository: achievementRepository,
      idGenerator: IdGenerator(clock: clock, random: Random(17)),
      clock: clock,
    );
    // Await the actual constructor-time reconciliation, not an event-loop delay.
    await controller.ready;
  });

  tearDown(() async {
    controller.dispose();
    await Future<void>.delayed(Duration.zero);
    await Hive.close();
    await tempDirectory.delete(recursive: true);
  });

  Future<GoalModel> createGoal({String endDay = '2026-12-12'}) {
    return controller.createGoal(
      name: 'Learn English',
      description: 'Daily practice',
      startDay: '2026-12-10',
      endDay: endDay,
      category: 'learning',
      priority: PriorityEnum.high,
    );
  }

  Future<List<TaskModel>> createDailySeries(GoalModel goal) async {
    await controller.addTask(
      goalId: goal.id,
      title: 'Read ten pages',
      dayKey: '2026-12-10',
      repeatDaily: true,
    );
    return controller.tasksForGoal(goal.id);
  }

  test('persists one task per day with a shared series ID', () async {
    final goal = await createGoal();
    final tasks = await createDailySeries(goal);

    expect(tasks.map((task) => task.dayKey), [
      '2026-12-10',
      '2026-12-11',
      '2026-12-12',
    ]);
    expect(tasks.map((task) => task.seriesId).toSet().length, 1);
    expect(tasks.every((task) => task.repeatDaily), isTrue);
    expect(taskRepository.getForGoal(goal.id).length, 3);
  });

  test(
    'daily task occurrences appear under their own local day only',
    () async {
      final goal = await createGoal();
      final tasks = await createDailySeries(goal);

      expect(controller.tasksForToday(goal.id).map((task) => task.id), [
        tasks.first.id,
      ]);

      manualClock.advance(const Duration(days: 1));
      await controller.refresh();

      expect(controller.tasksForToday(goal.id).map((task) => task.id), [
        tasks[1].id,
      ]);
    },
  );

  test(
    'metadata-only goal edits preserve task IDs and completion state',
    () async {
      final goal = await createGoal();
      final tasksBefore = await createDailySeries(goal);
      await controller.setTaskDone(taskId: tasksBefore.first.id, done: true);

      await controller.updateGoal(
        goalId: goal.id,
        name: 'English fluency',
        description: 'Updated description',
        startDay: goal.startDay,
        endDay: goal.endDay,
        category: 'career',
        priority: PriorityEnum.medium,
      );

      final tasksAfter = controller.tasksForGoal(goal.id);
      expect(
        tasksAfter.map((task) => task.id).toSet(),
        tasksBefore.map((task) => task.id).toSet(),
      );
      expect(tasksAfter.first.done, isTrue);
      expect(goalRepository.getById(goal.id)?.name, 'English fluency');
    },
  );

  test(
    'extending a goal preserves existing daily task IDs and appends new days',
    () async {
      final goal = await createGoal();
      final tasksBefore = await createDailySeries(goal);
      await controller.setTaskDone(taskId: tasksBefore.first.id, done: true);

      await controller.updateGoal(
        goalId: goal.id,
        name: goal.name,
        description: goal.description,
        startDay: goal.startDay,
        endDay: '2026-12-13',
        category: goal.category,
        priority: PriorityEnum.high,
      );

      final tasksAfter = controller.tasksForGoal(goal.id);
      expect(tasksAfter, hasLength(4));
      expect(tasksAfter.first.id, tasksBefore.first.id);
      expect(tasksAfter.first.done, isTrue);
      expect(
        tasksAfter.where((task) => task.dayKey == '2026-12-11').single.id,
        tasksBefore[1].id,
      );
      expect(
        tasksAfter.where((task) => task.dayKey == '2026-12-12').single.id,
        tasksBefore[2].id,
      );
      expect(tasksAfter.last.dayKey, '2026-12-13');
    },
  );

  test(
    'goal completion unlocks Goal Master once and never awards task XP',
    () async {
      final goal = await createGoal(endDay: '2026-12-10');
      final tasks = await createDailySeries(goal);
      expect(tasks, hasLength(1));

      final event = await controller.setTaskDone(
        taskId: tasks.single.id,
        done: true,
      );

      expect(event, isNotNull);
      expect(event!.badgeUnlockedNow, isTrue);
      expect(event.badgePersisted, isTrue);
      expect(event.progress.isComplete, isTrue);
      expect(goalRepository.getById(goal.id)?.isCompleted, isTrue);
      expect(
        achievementRepository.getByKey('goal_master')?.unlockedAt,
        isNotNull,
      );

      final secondGoal = await createGoal(endDay: '2026-12-10');
      final secondTask = await controller.addTask(
        goalId: secondGoal.id,
        title: 'Practice',
        dayKey: '2026-12-10',
        repeatDaily: false,
      );
      final secondEvent = await controller.setTaskDone(
        taskId: secondTask.id,
        done: true,
      );
      expect(secondEvent?.badgeUnlockedNow, isFalse);
      expect(secondEvent?.badgePersisted, isTrue);
      expect(achievementRepository.getAll(), hasLength(1));
    },
  );

  test(
    'deleting unfinished daily series never completes a goal by deletion',
    () async {
      final goal = await createGoal();
      final tasks = await createDailySeries(goal);
      await controller.setTaskDone(taskId: tasks.first.id, done: true);

      final completion = await controller.deleteTask(
        taskId: tasks[1].id,
        deleteUnfinishedSeries: true,
      );

      final visibleTasks = controller.tasksForGoal(goal.id);
      final storedTasks = taskRepository.getForGoal(goal.id);
      expect(visibleTasks, hasLength(1));
      expect(visibleTasks.single.done, isTrue);
      expect(visibleTasks.single.repeatDaily, isFalse);
      expect(visibleTasks.single.seriesId, isNull);
      expect(storedTasks, hasLength(3));
      expect(storedTasks.where((task) => task.cancelled), hasLength(2));
      expect(
        storedTasks
            .where((task) => task.cancelled)
            .every((task) => !task.repeatDaily && task.seriesId == null),
        isTrue,
      );
      expect(completion, isNull);
      expect(controller.progressFor(goal.id).completedTasks, 1);
      expect(controller.progressFor(goal.id).cancelledTasks, 2);
      expect(controller.progressFor(goal.id).remainingTasks, 0);
      expect(controller.progressFor(goal.id).totalTasks, 3);
      expect(goalRepository.getById(goal.id)?.isCompleted, isFalse);
      expect(achievementRepository.getAll(), isEmpty);
    },
  );

  test('completed task cannot be deleted from an active goal', () async {
    final goal = await createGoal();
    final completedTask = await controller.addTask(
      goalId: goal.id,
      title: 'Completed practice',
      dayKey: '2026-12-10',
      repeatDaily: false,
    );
    await controller.addTask(
      goalId: goal.id,
      title: 'Outstanding practice',
      dayKey: '2026-12-10',
      repeatDaily: false,
    );
    await controller.setTaskDone(taskId: completedTask.id, done: true);

    await expectLater(
      controller.deleteTask(taskId: completedTask.id),
      throwsA(isA<StateError>()),
    );
    expect(taskRepository.getById(completedTask.id)?.done, isTrue);
    expect(taskRepository.getById(completedTask.id)?.cancelled, isFalse);
    expect(controller.progressFor(goal.id).progress, 0.5);
    expect(goalRepository.getById(goal.id)?.isCompleted, isFalse);
  });

  test(
    'deleting the last unfinished one-off task does not award completion',
    () async {
      final goal = await createGoal();
      final first = await controller.addTask(
        goalId: goal.id,
        title: 'Completed practice',
        dayKey: '2026-12-10',
        repeatDaily: false,
      );
      final last = await controller.addTask(
        goalId: goal.id,
        title: 'Optional practice',
        dayKey: '2026-12-10',
        repeatDaily: false,
      );
      await controller.setTaskDone(taskId: first.id, done: true);

      final event = await controller.deleteTask(taskId: last.id);
      final stored = taskRepository.getById(last.id);
      expect(event, isNull);
      expect(stored?.cancelled, isTrue);
      expect(controller.progressFor(goal.id).completedTasks, 1);
      expect(controller.progressFor(goal.id).cancelledTasks, 1);
      expect(controller.progressFor(goal.id).totalTasks, 2);
      expect(goalRepository.getById(goal.id)?.isCompleted, isFalse);
      expect(achievementRepository.getAll(), isEmpty);
    },
  );

  test(
    'a deleted daily occurrence stays deleted after the goal is extended',
    () async {
      final goal = await createGoal();
      final tasks = await createDailySeries(goal);
      final deletedDay = tasks[1];

      await controller.deleteTask(taskId: deletedDay.id);
      expect(controller.tasksForGoal(goal.id).map((task) => task.dayKey), [
        '2026-12-10',
        '2026-12-12',
      ]);
      expect(taskRepository.getById(deletedDay.id)?.cancelled, isTrue);

      await controller.updateGoal(
        goalId: goal.id,
        name: goal.name,
        description: goal.description,
        startDay: goal.startDay,
        endDay: '2026-12-13',
        category: goal.category,
        priority: PriorityEnum.high,
      );

      expect(controller.tasksForGoal(goal.id).map((task) => task.dayKey), [
        '2026-12-10',
        '2026-12-12',
        '2026-12-13',
      ]);
      expect(taskRepository.getById(deletedDay.id)?.cancelled, isTrue);
    },
  );

  test('cancelled daily day is not resurrected after shrinking then extending goal', () async {
    final goal = await createGoal();
    final tasks = await createDailySeries(goal);
    final cancelled = tasks[1];
    await controller.deleteTask(taskId: cancelled.id);

    await controller.updateGoal(
      goalId: goal.id,
      name: goal.name,
      description: goal.description,
      startDay: goal.startDay,
      endDay: '2026-12-10',
      category: goal.category,
      priority: PriorityEnum.high,
    );
    expect(taskRepository.getById(cancelled.id)?.cancelled, isTrue);
    expect(controller.progressFor(goal.id).totalTasks, 1);

    await controller.updateGoal(
      goalId: goal.id,
      name: goal.name,
      description: goal.description,
      startDay: goal.startDay,
      endDay: '2026-12-13',
      category: goal.category,
      priority: PriorityEnum.high,
    );
    expect(controller.tasksForGoal(goal.id).map((task) => task.dayKey), [
      '2026-12-10',
      '2026-12-12',
      '2026-12-13',
    ]);
    expect(taskRepository.getById(cancelled.id)?.cancelled, isTrue);
  });

  test(
    'completed task cannot be moved outside the edited goal dates',
    () async {
      final goal = await createGoal();
      final tasks = await createDailySeries(goal);
      await controller.setTaskDone(taskId: tasks.first.id, done: true);

      await expectLater(
        controller.updateGoal(
          goalId: goal.id,
          name: goal.name,
          description: goal.description,
          startDay: '2026-12-11',
          endDay: goal.endDay,
          category: goal.category,
          priority: PriorityEnum.high,
        ),
        throwsA(isA<Exception>()),
      );
      expect(goalRepository.getById(goal.id)?.startDay, goal.startDay);
      expect(controller.tasksForGoal(goal.id).first.dayKey, '2026-12-10');
    },
  );

  test('completed goal allows metadata edits but rejects date edits', () async {
    final goal = await createGoal(endDay: '2026-12-10');
    final task = await controller.addTask(
      goalId: goal.id,
      title: 'Practice',
      dayKey: '2026-12-10',
      repeatDaily: false,
    );
    await controller.setTaskDone(taskId: task.id, done: true);

    await controller.updateGoal(
      goalId: goal.id,
      name: 'Completed English goal',
      description: goal.description,
      startDay: goal.startDay,
      endDay: goal.endDay,
      category: goal.category,
      priority: PriorityEnum.medium,
    );
    expect(goalRepository.getById(goal.id)?.name, 'Completed English goal');

    await expectLater(
      controller.updateGoal(
        goalId: goal.id,
        name: 'Completed English goal',
        description: goal.description,
        startDay: goal.startDay,
        endDay: '2026-12-11',
        category: goal.category,
        priority: PriorityEnum.medium,
      ),
      throwsA(isA<Exception>()),
    );
  });

  test('startup repairs a completed task whose goal write was interrupted', () async {
    final goal = await createGoal(endDay: '2026-12-10');
    final task = await controller.addTask(
      goalId: goal.id,
      title: 'Practice',
      dayKey: '2026-12-10',
      repeatDaily: false,
    );

    // Simulate a process kill after the task write but before goal/achievement
    // writes. Reopening the controller must reconcile the remaining records.
    final completedAt = clock.stamp().toUtc().millisecondsSinceEpoch;
    await taskRepository.update(task.copyWith(done: true, doneAt: completedAt));
    controller.dispose();
    await Future<void>.delayed(Duration.zero);

    controller = PlanController(
      goalRepository: goalRepository,
      taskRepository: taskRepository,
      achievementRepository: achievementRepository,
      idGenerator: IdGenerator(clock: clock, random: Random(19)),
      clock: clock,
    );
    await controller.ready;

    expect(goalRepository.getById(goal.id)?.isCompleted, isTrue);
    expect(goalRepository.getById(goal.id)?.completedAt, completedAt);
    expect(
      achievementRepository.getByKey('goal_master')?.unlockedAt,
      completedAt,
    );
  });

  test(
    'goal creation removes a record when Hive reports failure after insert',
    () async {
      goalRepository.failAfterNextInsert = true;

      await expectLater(createGoal(), throwsA(isA<StateError>()));

      expect(goalRepository.getAll(), isEmpty);
      expect(controller.goals, isEmpty);
    },
  );

  test('task creation restores the prior task set when batch write reports late failure', () async {
    final goal = await createGoal();
    final existing = await controller.addTask(
      goalId: goal.id,
      title: 'Existing task',
      dayKey: '2026-12-10',
      repeatDaily: false,
    );
    taskRepository.failAfterNextInsertAll = true;

    await expectLater(
      controller.addTask(
        goalId: goal.id,
        title: 'New task',
        dayKey: '2026-12-11',
        repeatDaily: true,
      ),
      throwsA(isA<StateError>()),
    );

    final remaining = taskRepository.getForGoal(goal.id);
    expect(remaining, hasLength(1));
    expect(remaining.single.id, existing.id);
    expect(remaining.single.title, 'Existing task');
    expect(controller.tasksForGoal(goal.id).map((task) => task.id), [
      existing.id,
    ]);
  });

  test('task completion restores its prior state when the task write reports late failure', () async {
    final goal = await createGoal(endDay: '2026-12-10');
    final task = await controller.addTask(
      goalId: goal.id,
      title: 'Practice',
      dayKey: '2026-12-10',
      repeatDaily: false,
    );
    taskRepository.failAfterNextUpdate = true;

    await expectLater(
      controller.setTaskDone(taskId: task.id, done: true),
      throwsA(isA<StateError>()),
    );

    expect(taskRepository.getById(task.id)?.done, isFalse);
    expect(goalRepository.getById(goal.id)?.isCompleted, isFalse);
    expect(achievementRepository.getAll(), isEmpty);
    expect(controller.progressFor(goal.id).progress, 0);
  });

  test('task completion restores both records when goal completion write reports late failure', () async {
    final goal = await createGoal(endDay: '2026-12-10');
    final task = await controller.addTask(
      goalId: goal.id,
      title: 'Practice',
      dayKey: '2026-12-10',
      repeatDaily: false,
    );
    goalRepository.failAfterNextUpdate = true;

    await expectLater(
      controller.setTaskDone(taskId: task.id, done: true),
      throwsA(isA<StateError>()),
    );

    expect(taskRepository.getById(task.id)?.done, isFalse);
    expect(goalRepository.getById(goal.id)?.isCompleted, isFalse);
    expect(achievementRepository.getAll(), isEmpty);
    expect(controller.progressFor(goal.id).progress, 0);
  });

  test(
    'metadata edit restores the prior goal when its write reports late failure',
    () async {
      final goal = await createGoal();
      goalRepository.failAfterNextUpdate = true;

      await expectLater(
        controller.updateGoal(
          goalId: goal.id,
          name: 'Updated name',
          description: goal.description,
          startDay: goal.startDay,
          endDay: goal.endDay,
          category: goal.category,
          priority: PriorityEnum.low,
        ),
        throwsA(isA<StateError>()),
      );

      final stored = goalRepository.getById(goal.id)!;
      expect(stored.name, goal.name);
      expect(stored.priorityKey, goal.priorityKey);
    },
  );

  test(
    'date edit restores both boxes when task replacement reports late failure',
    () async {
      final goal = await createGoal();
      final tasksBefore = await createDailySeries(goal);
      taskRepository.failAfterNextReplaceForGoal = true;

      await expectLater(
        controller.updateGoal(
          goalId: goal.id,
          name: goal.name,
          description: goal.description,
          startDay: goal.startDay,
          endDay: '2026-12-13',
          category: goal.category,
          priority: PriorityEnum.high,
        ),
        throwsA(isA<StateError>()),
      );

      expect(goalRepository.getById(goal.id)?.endDay, goal.endDay);
      final tasksAfter = taskRepository.getForGoal(goal.id);
      expect(
        tasksAfter.map((task) => task.id).toSet(),
        tasksBefore.map((task) => task.id).toSet(),
      );
      expect(
        tasksAfter.map((task) => task.dayKey),
        tasksBefore.map((task) => task.dayKey),
      );
      expect(controller.goalById(goal.id)?.endDay, goal.endDay);
    },
  );

  test('goal deletion restores both boxes when the goal delete reports late failure', () async {
    final goal = await createGoal();
    final tasksBefore = await createDailySeries(goal);
    goalRepository.failAfterNextDelete = true;

    await expectLater(
      controller.deleteGoal(goal.id),
      throwsA(isA<StateError>()),
    );

    expect(goalRepository.getById(goal.id), isNotNull);
    expect(
      taskRepository.getForGoal(goal.id).map((task) => task.id).toSet(),
      tasksBefore.map((task) => task.id).toSet(),
    );
    expect(controller.goalById(goal.id), isNotNull);
    expect(controller.tasksForGoal(goal.id), hasLength(3));
  });

  test(
    'goal deletion restores tasks when task-box deletion reports late failure',
    () async {
      final goal = await createGoal();
      final tasksBefore = await createDailySeries(goal);
      taskRepository.failAfterNextDeleteForGoal = true;

      await expectLater(
        controller.deleteGoal(goal.id),
        throwsA(isA<StateError>()),
      );

      expect(goalRepository.getById(goal.id), isNotNull);
      expect(
        taskRepository.getForGoal(goal.id).map((task) => task.id).toSet(),
        tasksBefore.map((task) => task.id).toSet(),
      );
      expect(controller.tasksForGoal(goal.id), hasLength(3));
    },
  );

  test('daily-series deletion restores every occurrence after a late cancellation failure', () async {
    final goal = await createGoal();
    final tasksBefore = await createDailySeries(goal);
    taskRepository.failAfterNextCancelUnfinishedSeries = true;

    await expectLater(
      controller.deleteTask(
        taskId: tasksBefore[1].id,
        deleteUnfinishedSeries: true,
      ),
      throwsA(isA<StateError>()),
    );

    final tasksAfter = taskRepository.getForGoal(goal.id);
    expect(
      tasksAfter.map((task) => task.id).toSet(),
      tasksBefore.map((task) => task.id).toSet(),
    );
    expect(tasksAfter.every((task) => !task.cancelled), isTrue);
    expect(controller.tasksForGoal(goal.id), hasLength(3));
    expect(controller.progressFor(goal.id).cancelledTasks, 0);
  });
}

/// Repository doubles that simulate an I/O Future failing after the write has
/// already reached Hive. This is the difficult failure window of a local
/// persistence operation and is not covered by throwing before the write.
class _FaultInjectingGoalRepository extends GoalRepository {
  _FaultInjectingGoalRepository(super.box);

  bool failAfterNextInsert = false;
  bool failAfterNextUpdate = false;
  bool failAfterNextDelete = false;

  @override
  Future<void> insert(GoalModel goal) async {
    await super.insert(goal);
    if (!failAfterNextInsert) return;
    failAfterNextInsert = false;
    throw StateError('Simulated failure after goal insert.');
  }

  @override
  Future<void> update(GoalModel goal) async {
    await super.update(goal);
    if (!failAfterNextUpdate) return;
    failAfterNextUpdate = false;
    throw StateError('Simulated failure after goal update.');
  }

  @override
  Future<void> delete(String id) async {
    await super.delete(id);
    if (!failAfterNextDelete) return;
    failAfterNextDelete = false;
    throw StateError('Simulated failure after goal delete.');
  }
}

class _FaultInjectingTaskRepository extends TaskRepository {
  _FaultInjectingTaskRepository(super.box);

  bool failAfterNextInsertAll = false;
  bool failAfterNextUpdate = false;
  bool failAfterNextReplaceForGoal = false;
  bool failAfterNextDeleteForGoal = false;
  bool failAfterNextCancelUnfinishedSeries = false;

  @override
  Future<void> insertAll(Iterable<TaskModel> tasks) async {
    await super.insertAll(tasks);
    if (!failAfterNextInsertAll) return;
    failAfterNextInsertAll = false;
    throw StateError('Simulated failure after task batch insert.');
  }

  @override
  Future<void> update(TaskModel task) async {
    await super.update(task);
    if (!failAfterNextUpdate) return;
    failAfterNextUpdate = false;
    throw StateError('Simulated failure after task update.');
  }

  @override
  Future<void> replaceForGoal(
    String goalId,
    Iterable<TaskModel> replacement,
  ) async {
    await super.replaceForGoal(goalId, replacement);
    if (!failAfterNextReplaceForGoal) return;
    failAfterNextReplaceForGoal = false;
    throw StateError('Simulated failure after task replacement.');
  }

  @override
  Future<void> deleteForGoal(String goalId) async {
    await super.deleteForGoal(goalId);
    if (!failAfterNextDeleteForGoal) return;
    failAfterNextDeleteForGoal = false;
    throw StateError('Simulated failure after deleting goal tasks.');
  }

  @override
  Future<void> cancelUnfinishedSeries(String seriesId) async {
    await super.cancelUnfinishedSeries(seriesId);
    if (!failAfterNextCancelUnfinishedSeries) return;
    failAfterNextCancelUnfinishedSeries = false;
    throw StateError('Simulated failure after cancelling a task series.');
  }
}
