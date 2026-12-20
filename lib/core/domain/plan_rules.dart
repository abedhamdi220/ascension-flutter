import 'package:life_game/core/clock.dart';
import 'package:life_game/core/constants/economy_config.dart';
import 'package:life_game/core/enums/priority_enum.dart';
import 'package:life_game/core/models/goal_model.dart';
import 'package:life_game/core/models/task_model.dart';

class PlanRuleFailure implements Exception {
  const PlanRuleFailure(this.message);
  final String message;
  @override
  String toString() => message;
}

class GoalProgress {
  const GoalProgress({
    required this.completedTasks,
    required this.cancelledTasks,
    required this.totalTasks,
    required this.progress,
    required this.level,
  });

  final int completedTasks;
  final int cancelledTasks;
  final int totalTasks;
  final double progress;
  final int level;


  int get remainingTasks => totalTasks - completedTasks - cancelledTasks;
  bool get isComplete => totalTasks > 0 && completedTasks == totalTasks;
}

class PlanOverview {
  const PlanOverview({required this.level, required this.progress});

  final int level;
  final double progress;
}

abstract final class PlanRules {
  static void validateGoal({
    required String name,
    required String startDay,
    required String endDay,
    required String category,
  }) {
    if (name.trim().isEmpty) {
      throw const PlanRuleFailure('Enter a goal name.');
    }
    if (category.trim().isEmpty) {
      throw const PlanRuleFailure('Choose a goal category.');
    }
    DayKey.parse(startDay);
    DayKey.parse(endDay);
    if (DayKey.daysBetween(startDay, endDay) < 0) {
      throw const PlanRuleFailure(
        'The end date must be on or after the start date.',
      );
    }
  }

  static void validateTaskDay({
    required GoalModel goal,
    required String dayKey,
    String? todayDay,
  }) {
    DayKey.parse(dayKey);
    if (DayKey.daysBetween(goal.startDay, dayKey) < 0 ||
        DayKey.daysBetween(dayKey, goal.endDay) < 0) {
      throw const PlanRuleFailure('A task must fall within the goal dates.');
    }
    if (todayDay != null) {
      DayKey.parse(todayDay);
      final earliestAllowedDay = DayKey.shift(
        todayDay,
        EconomyConfig.minDaysAhead,
      );
      if (DayKey.daysBetween(earliestAllowedDay, dayKey) < 0) {
        throw const PlanRuleFailure('A task cannot be scheduled before today.');
      }
    }
  }


  static List<String> dailyTaskDays({
    required String firstDay,
    required String endDay,
  }) {
    DayKey.parse(firstDay);
    DayKey.parse(endDay);
    final count = DayKey.daysBetween(firstDay, endDay) + 1;
    if (count <= 0) {
      throw const PlanRuleFailure(
        'The task date must not be after the goal end date.',
      );
    }
    if (count > EconomyConfig.maxTaskSeriesDays) {
      throw const PlanRuleFailure(
        'A daily task series cannot exceed 366 days. Choose a later start date or shorten the goal.',
      );
    }
    return List<String>.generate(
      count,
      (index) => DayKey.shift(firstDay, index),
      growable: false,
    );
  }


  static Iterable<TaskModel> tasksWithinGoal(
    GoalModel goal,
    Iterable<TaskModel> tasks,
  ) sync* {
    for (final task in tasks) {
      if (task.goalId != goal.id) continue;
      if (DayKey.daysBetween(goal.startDay, task.dayKey) < 0) continue;
      if (DayKey.daysBetween(task.dayKey, goal.endDay) < 0) continue;
      yield task;
    }
  }

  static GoalProgress evaluate(Iterable<TaskModel> tasks) {
    var total = 0;
    var completed = 0;
    var cancelled = 0;
    for (final task in tasks) {

      total++;
      if (task.cancelled) {
        cancelled++;
      } else if (task.done) {
        completed++;
      }
    }
    final progress = total == 0 ? 0.0 : completed / total;
    return GoalProgress(
      completedTasks: completed,
      cancelledTasks: cancelled,
      totalTasks: total,
      progress: progress.clamp(0.0, 1.0).toDouble(),
      level: goalLevel(completed: completed, total: total),
    );
  }


  static int goalLevel({required int completed, required int total}) {
    if (total <= 0) return 1;
    final safeCompleted = completed.clamp(0, total);
    if (safeCompleted == total) return 5;
    final scaled = safeCompleted * 100;
    if (scaled >= total * 75) return 4;
    if (scaled >= total * 50) return 3;
    if (scaled >= total * 25) return 2;
    return 1;
  }

  static int timeLeftDays({required String endDay, required String todayDay}) {
    final difference = DayKey.daysBetween(todayDay, endDay);
    return difference < 0 ? 0 : difference;
  }


  static List<GoalModel> sortGoals(Iterable<GoalModel> goals) {
    final result = goals.toList();
    result.sort((a, b) {
      final completion = (a.completedAt != null ? 1 : 0).compareTo(
        b.completedAt != null ? 1 : 0,
      );
      if (completion != 0) return completion;
      final priority = PriorityEnum.fromKey(b.priorityKey).sortRank
          .compareTo(PriorityEnum.fromKey(a.priorityKey).sortRank);
      if (priority != 0) return priority;
      final endDate = a.endDay.compareTo(b.endDay);
      if (endDate != 0) return endDate;
      final created = b.createdAt.compareTo(a.createdAt);
      return created != 0 ? created : a.id.compareTo(b.id);
    });
    return List.unmodifiable(result);
  }


  static PlanOverview overview({
    required Iterable<GoalModel> goals,
    required Iterable<TaskModel> tasks,
  }) {
    final activeGoals = goals.where((goal) => !goal.isCompleted).toList();
    if (activeGoals.isEmpty) return const PlanOverview(level: 1, progress: 0);

    final tasksByGoal = <String, List<TaskModel>>{};
    for (final task in tasks) {
      tasksByGoal.putIfAbsent(task.goalId, () => <TaskModel>[]).add(task);
    }

    var highestLevel = 1;
    var progressTotal = 0.0;
    for (final goal in activeGoals) {
      final metrics = evaluate(
        tasksWithinGoal(goal, tasksByGoal[goal.id] ?? const []),
      );
      if (metrics.level > highestLevel) highestLevel = metrics.level;
      progressTotal += metrics.progress;
    }

    return PlanOverview(
      level: highestLevel,
      progress: (progressTotal / activeGoals.length).clamp(0.0, 1.0).toDouble(),
    );
  }
}
