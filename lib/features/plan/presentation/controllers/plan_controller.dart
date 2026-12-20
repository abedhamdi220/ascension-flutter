import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:life_game/core/clock.dart';
import 'package:life_game/core/constants/economy_config.dart';
import 'package:life_game/core/constants/plan_constants.dart';
import 'package:life_game/core/data/repositories/achievement_repository.dart';
import 'package:life_game/core/data/repositories/goal_repository.dart';
import 'package:life_game/core/data/repositories/task_repository.dart';
import 'package:life_game/core/domain/plan_rules.dart';
import 'package:life_game/core/enums/priority_enum.dart';
import 'package:life_game/core/enums/request_status_enum.dart';
import 'package:life_game/core/id_generator.dart';
import 'package:life_game/core/mixins/safe_notify_mixin.dart';
import 'package:life_game/core/models/goal_model.dart';
import 'package:life_game/core/models/task_model.dart';

class GoalCompletionEvent {
  const GoalCompletionEvent({
    required this.goal,
    required this.progress,
    required this.badgeUnlockedNow,
    required this.badgePersisted,
  });

  final GoalModel goal;
  final GoalProgress progress;
  final bool badgeUnlockedNow;

  /// False only when the badge write failed; startup reconciliation retries it.
  final bool badgePersisted;
}

/// Coordinates the Plan feature. Tasks never write to PointsService and
/// therefore cannot award Character XP.
class PlanController extends ChangeNotifier with SafeNotifyMixin {
  PlanController({
    required this._goalRepository,
    required this._taskRepository,
    required this._achievementRepository,
    required this._idGenerator,
    required this._clock,
  }) {
    _reload();
    _goalSubscription = _goalRepository.watchChanges().listen((_) => _reload());
    _taskSubscription = _taskRepository.watchChanges().listen((_) => _reload());
    _scheduleDayBoundaryRefresh();
    _initialization = _repairGoalMasterAchievement();
  }

  final GoalRepository _goalRepository;
  final TaskRepository _taskRepository;
  final AchievementRepository _achievementRepository;
  final IdGenerator _idGenerator;
  final GuardedClock _clock;

  late final StreamSubscription<void> _goalSubscription;
  late final StreamSubscription<void> _taskSubscription;
  late final Future<void> _initialization;
  Future<void> _mutationTail = Future<void>.value();
  Timer? _dayBoundaryTimer;

  List<GoalModel> _goals = const [];
  List<TaskModel> _tasks = const [];
  RequestStatusEnum _status = RequestStatusEnum.initial;
  Object? _loadError;

  List<GoalModel> get goals => _goals;
  RequestStatusEnum get status => _status;
  Object? get loadError => _loadError;
  String get todayDayKey => DayKey.of(_clock.now());

  /// Completes after startup Goal Master reconciliation has been attempted.
  /// Exposed for deterministic tests and startup diagnostics.
  Future<void> get ready => _initialization;

  GoalModel? goalById(String id) => _goalRepository.getById(id);

  List<TaskModel> tasksForGoal(String goalId) {
    final goal = _goalRepository.getById(goalId);
    if (goal == null) return const [];
    final result = PlanRules.tasksWithinGoal(
      goal,
      _tasks,
    ).where((task) => !task.cancelled).toList();
    result.sort((a, b) {
      final byDay = a.dayKey.compareTo(b.dayKey);
      return byDay != 0 ? byDay : a.id.compareTo(b.id);
    });
    return List.unmodifiable(result);
  }

  List<TaskModel> tasksForToday(String goalId) =>
      tasksForGoal(goalId)
          .where((task) => task.dayKey == todayDayKey)
          .toList(growable: false);

  GoalProgress progressFor(String goalId) {
    final goal = _goalRepository.getById(goalId);
    if (goal == null) {
      return PlanRules.evaluate(const <TaskModel>[]);
    }
    return PlanRules.evaluate(PlanRules.tasksWithinGoal(goal, _tasks));
  }

  int timeLeftFor(GoalModel goal) =>
      PlanRules.timeLeftDays(endDay: goal.endDay, todayDay: todayDayKey);

  bool canScheduleTask(GoalModel goal) {
    final earliestAllowedDay = DayKey.shift(
      todayDayKey,
      EconomyConfig.minDaysAhead,
    );
    return DayKey.daysBetween(earliestAllowedDay, goal.endDay) >= 0;
  }

  Future<T> _serialize<T>(Future<T> Function() operation) {
    final completer = Completer<T>();
    _mutationTail = _mutationTail.then((_) async {
      try {
        completer.complete(await operation());
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });
    return completer.future;
  }

  Future<void> refresh() async {
    _reload();
    _scheduleDayBoundaryRefresh();
  }

  /// Keeps time-left values current if the app stays in the foreground across
  /// local midnight without any goal/task repository mutation.
  void _scheduleDayBoundaryRefresh() {
    _dayBoundaryTimer?.cancel();
    final now = _clock.now().toLocal();
    final nextLocalMidnight = DateTime(now.year, now.month, now.day + 1);
    final untilBoundary = nextLocalMidnight.difference(now);
    final delay =
        (untilBoundary.isNegative ? Duration.zero : untilBoundary) +
        const Duration(milliseconds: 100);

    _dayBoundaryTimer = Timer(delay, () {
      _dayBoundaryTimer = null;
      if (isDisposed) return;
      _reload();
      _scheduleDayBoundaryRefresh();
    });
  }

  Future<GoalModel> createGoal({
    required String name,
    required String description,
    required String startDay,
    required String endDay,
    required String category,
    required PriorityEnum priority,
  }) => _serialize(() async {
    PlanRules.validateGoal(
      name: name,
      startDay: startDay,
      endDay: endDay,
      category: category,
    );
    final now = _clock.stamp().toUtc().millisecondsSinceEpoch;
    final goal = GoalModel(
      id: _idGenerator.next(),
      name: name.trim(),
      description: description.trim(),
      startDay: startDay,
      endDay: endDay,
      category: category.trim(),
      priorityKey: priority.name,
      createdAt: now,
    );
    try {
      await _goalRepository.insert(goal);
    } catch (error, stackTrace) {
      // A Hive write can reach the box before its Future reports a failure.
      // Remove the new record as well, so a retry cannot create a hidden goal.
      await _attemptRollback(() async {
        if (_goalRepository.getById(goal.id) != null) {
          await _goalRepository.delete(goal.id);
        }
      }, description: 'rolling back a partially persisted goal creation');
      _reload();
      Error.throwWithStackTrace(error, stackTrace);
    }
    _reload();
    return goal;
  });

  Future<void> updateGoal({
    required String goalId,
    required String name,
    required String description,
    required String startDay,
    required String endDay,
    required String category,
    required PriorityEnum priority,
  }) => _serialize(() async {
    final existing = _goalRepository.getById(goalId);
    if (existing == null) throw StateError('Goal $goalId does not exist.');
    PlanRules.validateGoal(
      name: name,
      startDay: startDay,
      endDay: endDay,
      category: category,
    );

    final updated = existing.copyWith(
      name: name.trim(),
      description: description.trim(),
      startDay: startDay,
      endDay: endDay,
      category: category.trim(),
      priorityKey: priority.name,
    );
    final currentTasks = _taskRepository.getForGoal(goalId);
    final datesChanged =
        existing.startDay != updated.startDay ||
        existing.endDay != updated.endDay;
    if (existing.isCompleted && datesChanged) {
      throw const PlanRuleFailure(
        'Dates cannot be changed after a goal is completed.',
      );
    }

    // A completed task is a historical fact. Do not silently move it outside
    // the goal's new date interval when the user edits the goal dates.
    if (datesChanged) {
      final completedOutsideNewRange = currentTasks.any((task) {
        if (!task.done || task.cancelled) return false;
        return DayKey.daysBetween(updated.startDay, task.dayKey) < 0 ||
            DayKey.daysBetween(task.dayKey, updated.endDay) < 0;
      });
      if (completedOutsideNewRange) {
        throw const PlanRuleFailure(
          'Goal dates cannot exclude a task that has already been completed.',
        );
      }
    }

    // Metadata edits must not recreate tasks or change their persistent IDs.
    if (!datesChanged) {
      try {
        await _goalRepository.update(updated);
      } catch (error, stackTrace) {
        await _restoreGoalAfterFailure(existing);
        _reload();
        Error.throwWithStackTrace(error, stackTrace);
      }
      _reload();
      return;
    }

    final rebalancedTasks = _reconcileTasksForGoal(
      updated: updated,
      tasks: currentTasks,
    );
    if (!existing.isCompleted &&
        PlanRules.evaluate(PlanRules.tasksWithinGoal(updated, rebalancedTasks))
            .isComplete) {
      throw const PlanRuleFailure(
        'Changing the goal dates cannot complete it by removing unfinished tasks. Complete the remaining task first.',
      );
    }

    // Hive has no cross-box transaction. Update the goal and replace its task
    // set with explicit rollback to keep date edits recoverable on I/O failure.
    try {
      await _goalRepository.update(updated);
      await _taskRepository.replaceForGoal(goalId, rebalancedTasks);
    } catch (error, stackTrace) {
      // Roll back both boxes even when a repository throws after its final
      // write has already reached Hive. Replacing tasks again is intentional:
      // it also repairs a partially committed replacement operation.
      await _attemptRollback(
        () => _taskRepository.replaceForGoal(goalId, currentTasks),
        description: 'restoring tasks after a failed goal-date edit',
      );
      await _restoreGoalAfterFailure(existing);
      _reload();
      Error.throwWithStackTrace(error, stackTrace);
    }
    _reload();
  });

  List<TaskModel> _reconcileTasksForGoal({
    required GoalModel updated,
    required List<TaskModel> tasks,
  }) {
    final result = <TaskModel>[];
    final repeated = <String, List<TaskModel>>{};

    for (final task in tasks) {
      final seriesId = task.seriesId;
      final inUpdatedRange =
          DayKey.daysBetween(updated.startDay, task.dayKey) >= 0 &&
          DayKey.daysBetween(task.dayKey, updated.endDay) >= 0;
      if (task.repeatDaily && seriesId != null) {
        // Keep cancellation tombstones even outside the current date interval.
        // A later extension must not recreate a day the user explicitly removed.
        repeated.putIfAbsent(seriesId, () => <TaskModel>[]).add(task);
      } else if (inUpdatedRange || task.cancelled) {
        result.add(task);
      }
    }

    for (final entry in repeated.entries) {
      final seriesTasks = entry.value;
      seriesTasks.sort((a, b) => a.dayKey.compareTo(b.dayKey));
      final firstDay = seriesTasks.first.dayKey;
      final effectiveStart = firstDay.compareTo(updated.startDay) < 0
          ? updated.startDay
          : firstDay;
      final existingCompletedDays = <String>{
        for (final task in seriesTasks.where(
          (task) => task.done && !task.cancelled,
        ))
          task.dayKey,
      };
      final cancelledDays = <String>{
        for (final task in seriesTasks.where((task) => task.cancelled))
          task.dayKey,
      };
      final existingPendingByDay = <String, TaskModel>{
        for (final task in seriesTasks.where(
          (task) =>
              !task.done &&
              !task.cancelled &&
              DayKey.daysBetween(updated.startDay, task.dayKey) >= 0 &&
              DayKey.daysBetween(task.dayKey, updated.endDay) >= 0,
        ))
          task.dayKey: task,
      };
      result.addAll(seriesTasks.where((task) => task.done && !task.cancelled));
      result.addAll(seriesTasks.where((task) => task.cancelled));

      if (effectiveStart.compareTo(updated.endDay) > 0) continue;
      final targetDays = PlanRules.dailyTaskDays(
        firstDay: effectiveStart,
        endDay: updated.endDay,
      );
      for (final day in targetDays) {
        if (existingCompletedDays.contains(day) ||
            cancelledDays.contains(day)) {
          continue;
        }
        // Keep IDs for already-scheduled days; only newly added dates need a
        // new task identity when a goal's end date is extended.
        final existing = existingPendingByDay[day];
        result.add(
          existing ??
              TaskModel(
                id: _idGenerator.next(),
                goalId: updated.id,
                title: seriesTasks.first.title,
                dayKey: day,
                done: false,
                repeatDaily: true,
                seriesId: entry.key,
              ),
        );
      }
    }

    return List.unmodifiable(result);
  }

  Future<TaskModel> addTask({
    required String goalId,
    required String title,
    required String dayKey,
    required bool repeatDaily,
  }) => _serialize(() async {
    final goal = _goalRepository.getById(goalId);
    if (goal == null) throw StateError('Goal $goalId does not exist.');
    if (goal.isCompleted) {
      throw StateError('A completed goal cannot receive new tasks.');
    }
    final cleanTitle = title.trim();
    if (cleanTitle.isEmpty) throw const PlanRuleFailure('Enter a task name.');
    PlanRules.validateTaskDay(
      goal: goal,
      dayKey: dayKey,
      todayDay: todayDayKey,
    );

    final seriesId = repeatDaily ? _idGenerator.next() : null;
    final days = repeatDaily
        ? PlanRules.dailyTaskDays(firstDay: dayKey, endDay: goal.endDay)
        : <String>[dayKey];
    final created = <TaskModel>[
      for (final day in days)
        TaskModel(
          id: _idGenerator.next(),
          goalId: goalId,
          title: cleanTitle,
          dayKey: day,
          done: false,
          repeatDaily: repeatDaily,
          seriesId: seriesId,
        ),
    ];
    final previousTasks = _taskRepository.getForGoal(goalId);
    try {
      await _taskRepository.insertAll(created);
    } catch (error, stackTrace) {
      // TaskRepository already rolls back ordinary partial writes. This outer
      // reconciliation also covers a failure reported after insertAll returns
      // from Hive with the complete batch persisted.
      await _attemptRollback(
        () => _taskRepository.replaceForGoal(goalId, previousTasks),
        description: 'restoring tasks after a failed task creation',
      );
      _reload();
      Error.throwWithStackTrace(error, stackTrace);
    }
    _reload();
    return created.first;
  });

  /// Returns a completion event only when this call completes the goal.
  Future<GoalCompletionEvent?> setTaskDone({
    required String taskId,
    required bool done,
  }) => _serialize(() async {
    final task = _taskRepository.getById(taskId);
    if (task == null) throw StateError('Task $taskId does not exist.');
    final goal = _goalRepository.getById(task.goalId);
    if (goal == null) throw StateError('Goal ${task.goalId} does not exist.');
    if (goal.isCompleted) {
      throw StateError('A completed goal is locked.');
    }
    if (task.cancelled) throw StateError('A deleted task cannot be completed.');
    if (task.done == done) return null;

    final timestamp = done
        ? _clock.stamp().toUtc().millisecondsSinceEpoch
        : null;
    final updatedTask = task.copyWith(
      done: done,
      doneAt: timestamp,
      clearDoneAt: !done,
    );

    try {
      await _taskRepository.update(updatedTask);
      final event = await _completeGoalIfReady(goal);
      // Update the controller's snapshot before returning a completion event;
      // the UI must not depend on Hive watch delivery timing.
      _reload();
      return event;
    } catch (error, stackTrace) {
      // Keep the task and goal state aligned if the completion record fails.
      await _attemptRollback(
        () => _taskRepository.update(task),
        description: 'restoring a task after a failed completion operation',
      );
      await _attemptRollback(() async {
        final latestGoal = _goalRepository.getById(goal.id);
        if (!goal.isCompleted && latestGoal?.isCompleted == true) {
          final current = _goalRepository.getById(goal.id);
          if (current == null) {
            await _goalRepository.insert(goal);
          } else {
            await _goalRepository.update(goal);
          }
        }
      }, description: 'restoring goal state after a failed task completion');
      _reload();
      Error.throwWithStackTrace(error, stackTrace);
    }
  });

  Future<GoalCompletionEvent?> _completeGoalIfReady(GoalModel goal) async {
    final currentGoal = _goalRepository.getById(goal.id);
    if (currentGoal == null || currentGoal.isCompleted) return null;

    final progress = PlanRules.evaluate(
      PlanRules.tasksWithinGoal(
        currentGoal,
        _taskRepository.getForGoal(currentGoal.id),
      ),
    );
    if (!progress.isComplete) return null;

    final completedAt = _clock.stamp().toUtc().millisecondsSinceEpoch;
    final completedGoal = currentGoal.copyWith(completedAt: completedAt);
    await _goalRepository.update(completedGoal);

    var badgeUnlocked = false;
    var badgePersisted = true;
    try {
      badgeUnlocked = await _achievementRepository.unlockIfAbsent(
        key: PlanConstants.goalMasterAchievementKey,
        unlockedAt: completedAt,
      );
    } catch (error, stackTrace) {
      badgePersisted = false;
      // Goal completion is durable; startup reconciliation retries this write.
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'life game Plan controller',
          context: ErrorDescription('while persisting the Goal Master badge'),
        ),
      );
    }

    return GoalCompletionEvent(
      goal: completedGoal,
      progress: progress,
      badgeUnlockedNow: badgeUnlocked,
      badgePersisted: badgePersisted,
    );
  }

  Future<GoalCompletionEvent?> deleteTask({
    required String taskId,
    bool deleteUnfinishedSeries = false,
  }) => _serialize(() async {
    final task = _taskRepository.getById(taskId);
    if (task == null) return null;
    final goal = _goalRepository.getById(task.goalId);
    if (goal == null) throw StateError('Goal ${task.goalId} does not exist.');
    if (goal.isCompleted) {
      throw StateError('A completed goal is locked.');
    }
    if (task.done && !task.cancelled) {
      throw StateError('A completed task cannot be deleted. Undo it first.');
    }
    final previousTasks = _taskRepository.getForGoal(task.goalId);
    final seriesId = task.seriesId;
    try {
      if (deleteUnfinishedSeries && task.repeatDaily && seriesId != null) {
        await _taskRepository.cancelUnfinishedSeries(seriesId);
      } else if (task.repeatDaily && seriesId != null) {
        await _taskRepository.cancelDailyInstance(taskId);
      } else {
        await _taskRepository.cancelTask(taskId);
      }
      final event = await _completeGoalIfReady(goal);
      if (event == null) _reload();
      return event;
    } catch (error, stackTrace) {
      await _attemptRollback(
        () => _taskRepository.replaceForGoal(task.goalId, previousTasks),
        description: 'restoring tasks after a failed task deletion',
      );
      await _attemptRollback(() async {
        final latestGoal = _goalRepository.getById(goal.id);
        if (!goal.isCompleted && latestGoal?.isCompleted == true) {
          final current = _goalRepository.getById(goal.id);
          if (current == null) {
            await _goalRepository.insert(goal);
          } else {
            await _goalRepository.update(goal);
          }
        }
      }, description: 'restoring goal state after a failed task deletion');
      _reload();
      Error.throwWithStackTrace(error, stackTrace);
    }
  });

  Future<void> deleteGoal(String goalId) => _serialize(() async {
    final existing = _goalRepository.getById(goalId);
    if (existing == null) return;
    final previousTasks = _taskRepository.getForGoal(goalId);
    try {
      await _taskRepository.deleteForGoal(goalId);
      await _goalRepository.delete(goalId);
    } catch (error, stackTrace) {
      // Hive has no transaction spanning two boxes. Restore both sides of the
      // relationship when either deletion reports an I/O failure.
      await _attemptRollback(() async {
        if (_goalRepository.getById(goalId) == null) {
          await _goalRepository.insert(existing);
        }
      }, description: 'restoring the goal after a failed goal deletion');
      await _attemptRollback(
        () => _taskRepository.replaceForGoal(goalId, previousTasks),
        description: 'restoring tasks after a failed goal deletion',
      );
      _reload();
      Error.throwWithStackTrace(error, stackTrace);
    }
    _reload();
  });

  Future<void> _repairGoalMasterAchievement() => _serialize(() async {
    try {
      final allGoals = _goalRepository.getAll();
      final completionTimes = <int>[];

      // Recover the interrupted sequence where the final task was written but
      // the goal completion record was not, e.g. a process kill between boxes.
      for (final goal in allGoals.where((item) => !item.isCompleted)) {
        final goalTasks = _taskRepository.getForGoal(goal.id);
        final progress = PlanRules.evaluate(
          PlanRules.tasksWithinGoal(goal, goalTasks),
        );
        if (!progress.isComplete) continue;
        final doneTimes =
            goalTasks
                .where((task) => task.doneAt != null && task.doneAt! > 0)
                .map((task) => task.doneAt!)
                .toList(growable: false)
              ..sort();
        final completedAt = doneTimes.isEmpty
            ? _clock.stamp().toUtc().millisecondsSinceEpoch
            : doneTimes.last;
        await _goalRepository.update(goal.copyWith(completedAt: completedAt));
        completionTimes.add(completedAt);
      }

      completionTimes.addAll(
        allGoals
            .where((goal) => goal.isCompleted)
            .map((goal) => goal.completedAt!),
      );
      if (completionTimes.isEmpty) return;
      completionTimes.sort();
      await _achievementRepository.unlockIfAbsent(
        key: PlanConstants.goalMasterAchievementKey,
        unlockedAt: completionTimes.first,
      );
      _reload();
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'life game Plan controller',
          context: ErrorDescription('while repairing Plan completion state'),
        ),
      );
    }
  });

  Future<void> _restoreGoalAfterFailure(GoalModel original) async {
    await _attemptRollback(() async {
      if (_goalRepository.getById(original.id) == null) {
        await _goalRepository.insert(original);
      } else {
        await _goalRepository.update(original);
      }
    }, description: 'restoring goal ${original.id} after a failed mutation');
  }

  Future<void> _attemptRollback(
    Future<void> Function() rollback, {
    required String description,
  }) async {
    try {
      await rollback();
    } catch (error, stackTrace) {
      // Preserve the original operation error for the caller. A rollback
      // failure is still surfaced to Flutter's diagnostics for investigation.
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'life game Plan controller',
          context: ErrorDescription(description),
        ),
      );
    }
  }

  void _reload() {
    if (isDisposed) return;
    try {
      _goals = PlanRules.sortGoals(_goalRepository.getAll());
      _tasks = _taskRepository.getAll();
      _loadError = null;
      _status = _goals.isEmpty
          ? RequestStatusEnum.empty
          : RequestStatusEnum.success;
    } catch (error) {
      _goals = const [];
      _tasks = const [];
      _loadError = error;
      _status = RequestStatusEnum.failure;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _dayBoundaryTimer?.cancel();
    _dayBoundaryTimer = null;
    unawaited(_goalSubscription.cancel());
    unawaited(_taskSubscription.cancel());
    super.dispose();
  }
}
