import 'package:flutter_test/flutter_test.dart';
import 'package:life_game/core/domain/plan_rules.dart';
import 'package:life_game/core/enums/priority_enum.dart';
import 'package:life_game/core/models/goal_model.dart';
import 'package:life_game/core/models/task_model.dart';

void main() {
  const goal = GoalModel(
    id: 'goal-1',
    name: 'Learn English',
    description: '',
    startDay: '2026-12-01',
    endDay: '2026-12-10',
    category: 'learning',
    priorityKey: 'high',
    createdAt: 1,
  );

  TaskModel task(String id, {required bool done, String day = '2026-12-01'}) =>
      TaskModel(
        id: id,
        goalId: goal.id,
        title: 'Read',
        dayKey: day,
        done: done,
        doneAt: done ? 1 : null,
        repeatDaily: false,
      );

  group('PlanRules.goalLevel', () {
    test('8 of 20 tasks is 40 percent and level 2', () {
      final tasks = [
        for (var i = 0; i < 8; i++) task('done-$i', done: true),
        for (var i = 0; i < 12; i++) task('open-$i', done: false),
      ];
      final progress = PlanRules.evaluate(tasks);
      expect(progress.completedTasks, 8);
      expect(progress.totalTasks, 20);
      expect(progress.progress, 0.4);
      expect(progress.level, 2);
    });

    test('5 of 10 tasks is level 3', () {
      expect(PlanRules.goalLevel(completed: 5, total: 10), 3);
    });

    test('zero tasks is zero percent and level 1, never complete', () {
      final progress = PlanRules.evaluate(const <TaskModel>[]);
      expect(progress.progress, 0);
      expect(progress.level, 1);
      expect(progress.isComplete, isFalse);
    });

    test('a complete goal is level 5', () {
      expect(PlanRules.goalLevel(completed: 20, total: 20), 5);
    });
  });

  group('PlanRules task dates', () {
    test('daily task series includes first day and goal end day', () {
      expect(
        PlanRules.dailyTaskDays(firstDay: '2026-12-08', endDay: '2026-12-10'),
        ['2026-12-08', '2026-12-09', '2026-12-10'],
      );
    });

    test('daily task series rejects more than 366 instances', () {
      expect(
        () => PlanRules.dailyTaskDays(
          firstDay: '2026-01-01',
          endDay: '2027-01-02',
        ),
        throwsA(isA<PlanRuleFailure>()),
      );
    });

    test('daily task series accepts exactly 366 instances', () {
      final days = PlanRules.dailyTaskDays(
        firstDay: '2026-01-01',
        endDay: '2027-01-01',
      );
      expect(days, hasLength(366));
      expect(days.first, '2026-01-01');
      expect(days.last, '2027-01-01');
    });

    test('task dates cannot be scheduled before today', () {
      expect(
        () => PlanRules.validateTaskDay(
          goal: goal,
          dayKey: '2026-12-09',
          todayDay: '2026-12-10',
        ),
        throwsA(isA<PlanRuleFailure>()),
      );
      expect(
        () => PlanRules.validateTaskDay(
          goal: goal,
          dayKey: '2026-12-10',
          todayDay: '2026-12-10',
        ),
        returnsNormally,
      );
    });

    test('task date must be inside the goal interval', () {
      expect(
        () => PlanRules.validateTaskDay(goal: goal, dayKey: '2026-11-30'),
        throwsA(isA<PlanRuleFailure>()),
      );
      expect(
        () => PlanRules.validateTaskDay(goal: goal, dayKey: '2026-12-11'),
        throwsA(isA<PlanRuleFailure>()),
      );
    });

    test('goal end date cannot precede start date', () {
      expect(
        () => PlanRules.validateGoal(
          name: 'Goal',
          startDay: '2026-12-10',
          endDay: '2026-12-09',
          category: 'learning',
        ),
        throwsA(isA<PlanRuleFailure>()),
      );
    });

    test('time left never becomes negative', () {
      expect(
        PlanRules.timeLeftDays(endDay: '2026-12-01', todayDay: '2026-12-05'),
        0,
      );
      expect(
        PlanRules.timeLeftDays(endDay: '2026-12-10', todayDay: '2026-12-05'),
        5,
      );
    });
  });

  test('completed goals sort after active goals; priority only orders active goals', () {
    final low = goal.copyWith(priorityKey: PriorityEnum.low.name);
    final completedHigh = goal.copyWith(completedAt: 2);
    final sorted = PlanRules.sortGoals([completedHigh, low, goal]);
    expect(sorted, [goal, low, completedHigh]);
  });

  test(
    'Home overview uses highest active level and averages active progress',
    () {
      const secondGoal = GoalModel(
        id: 'goal-2',
        name: 'Run',
        description: '',
        startDay: '2026-12-01',
        endDay: '2026-12-10',
        category: 'health',
        priorityKey: 'medium',
        createdAt: 2,
      );
      final completedGoal = goal.copyWith(completedAt: 3);
      final goals = [goal, secondGoal, completedGoal];
      final tasks = [
        for (var i = 0; i < 5; i++) task('a$i', done: i < 4),
        for (var i = 0; i < 4; i++)
          TaskModel(
            id: 'b$i',
            goalId: 'goal-2',
            title: 'Run',
            dayKey: '2026-12-01',
            done: i < 2,
            doneAt: i < 2 ? 1 : null,
            repeatDaily: false,
          ),
      ];
      final overview = PlanRules.overview(goals: goals, tasks: tasks);
      expect(overview.level, 4);
      expect(overview.progress, closeTo(0.65, 0.000001));
    },
  );

  test(
    'cancelled tasks remain in the denominator and never count as complete',
    () {
      final progress = PlanRules.evaluate([
        task('done', done: true),
        task('cancelled', done: false).copyWith(cancelled: true),
      ]);
      expect(progress.completedTasks, 1);
      expect(progress.cancelledTasks, 1);
      expect(progress.totalTasks, 2);
      expect(progress.remainingTasks, 0);
      expect(progress.progress, 0.5);
      expect(progress.isComplete, isFalse);
    },
  );

  test('cancelled tombstones outside the current goal range do not affect progress', () {
    final progress = PlanRules.evaluate(
      PlanRules.tasksWithinGoal(goal, [
        task('inside', done: true, day: '2026-12-10'),
        task(
          'outside',
          done: false,
          day: '2026-12-11',
        ).copyWith(cancelled: true),
      ]),
    );
    expect(progress.completedTasks, 1);
    expect(progress.totalTasks, 1);
    expect(progress.isComplete, isTrue);
  });

  test('Home overview excludes out-of-range cancellation tombstones', () {
    final tasks = [
      task('done', done: true, day: '2026-12-10'),
      task(
        'outside-cancelled',
        done: false,
        day: '2026-12-11',
      ).copyWith(cancelled: true),
    ];
    final overview = PlanRules.overview(goals: [goal], tasks: tasks);
    expect(overview.progress, 1);
    expect(overview.level, 5);
  });

  test('Home overview defaults to level 1 and zero without active goals', () {
    final completedGoal = goal.copyWith(completedAt: 2);
    final overview = PlanRules.overview(
      goals: [completedGoal],
      tasks: const [],
    );
    expect(overview.level, 1);
    expect(overview.progress, 0);
  });

  group('PlanRules goal level boundaries', () {
    test('uses inclusive documented percentage boundaries', () {
      expect(PlanRules.goalLevel(completed: 24, total: 100), 1);
      expect(PlanRules.goalLevel(completed: 25, total: 100), 2);
      expect(PlanRules.goalLevel(completed: 49, total: 100), 2);
      expect(PlanRules.goalLevel(completed: 50, total: 100), 3);
      expect(PlanRules.goalLevel(completed: 74, total: 100), 3);
      expect(PlanRules.goalLevel(completed: 75, total: 100), 4);
      expect(PlanRules.goalLevel(completed: 99, total: 100), 4);
      expect(PlanRules.goalLevel(completed: 100, total: 100), 5);
    });
  });

  test('cancelled work remains in denominator and cannot unlock level 5', () {
    final tasks = [
      for (var i = 0; i < 9; i++) task('done-$i', done: true),
      task('cancelled', done: false).copyWith(cancelled: true),
    ];
    final result = PlanRules.evaluate(tasks);
    expect(result.progress, 0.9);
    expect(result.level, 4);
    expect(result.isComplete, isFalse);
  });
}
