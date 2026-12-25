import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:life_game/core/constants/constants.dart';
import 'package:life_game/core/data/local/plan_hive_adapters.dart';
import 'package:life_game/core/data/repositories/task_repository.dart';
import 'package:life_game/core/models/task_model.dart';

void main() {
  late Directory tempDirectory;
  late Box<TaskModel> box;
  late TaskRepository repository;

  setUp(() async {
    tempDirectory = await Directory.systemTemp.createTemp(
      'life-game-task-repository-',
    );
    Hive.init(tempDirectory.path);
    if (!Hive.isAdapterRegistered(HiveTypeIds.task)) {
      Hive.registerAdapter(TaskModelAdapter());
    }
    box = await Hive.openBox<TaskModel>(BoxNames.task);
    repository = TaskRepository(box);
  });

  tearDown(() async {
    await Hive.close();
    await tempDirectory.delete(recursive: true);
  });

  TaskModel task({
    required String id,
    String goalId = 'goal-1',
    String title = 'Task',
    String dayKey = '2026-12-23',
    bool done = false,
    int? doneAt,
    bool repeatDaily = false,
    String? seriesId,
    bool cancelled = false,
  }) => TaskModel(
    id: id,
    goalId: goalId,
    title: title,
    dayKey: dayKey,
    done: done,
    doneAt: doneAt,
    repeatDaily: repeatDaily,
    seriesId: seriesId,
    cancelled: cancelled,
  );

  test(
    'insertAll persists the validated set and rejects duplicates before writes',
    () async {
      await repository.insertAll([
        task(id: 'task-1'),
        task(id: 'task-2', dayKey: '2026-12-24'),
      ]);

      expect(repository.getForGoal('goal-1').map((item) => item.id), [
        'task-1',
        'task-2',
      ]);

      await expectLater(
        repository.insertAll([
          task(id: 'task-3'),
          task(id: 'task-3', dayKey: '2026-12-24'),
        ]),
        throwsStateError,
      );
      await expectLater(
        repository.insertAll([task(id: 'task-1')]),
        throwsStateError,
      );

      expect(box.keys.toSet(), {'task-1', 'task-2'});
    },
  );

  test(
    'replaceForGoal writes the replacement set and preserves other goals',
    () async {
      await repository.insertAll([
        task(id: 'keep', title: 'Old title'),
        task(id: 'remove'),
        task(id: 'other-goal', goalId: 'goal-2'),
      ]);

      await repository.replaceForGoal('goal-1', [
        task(id: 'keep', title: 'Updated title'),
        task(id: 'new'),
      ]);

      expect(repository.getForGoal('goal-1').map((item) => item.id), [
        'keep',
        'new',
      ]);
      expect(repository.getById('keep')?.title, 'Updated title');
      expect(repository.getById('remove'), isNull);
      expect(repository.getById('other-goal')?.goalId, 'goal-2');
    },
  );

  test(
    'replaceForGoal refuses IDs owned by another goal without changing data',
    () async {
      await repository.insertAll([
        task(id: 'goal-1-task'),
        task(id: 'goal-2-task', goalId: 'goal-2'),
      ]);

      await expectLater(
        repository.replaceForGoal('goal-1', [task(id: 'goal-2-task')]),
        throwsStateError,
      );

      expect(repository.getById('goal-1-task'), isNotNull);
      expect(repository.getById('goal-2-task')?.goalId, 'goal-2');
    },
  );

  test('cancelUnfinishedSeries preserves completions and cancels only unfinished instances', () async {
    await repository.insertAll([
      task(
        id: 'completed',
        done: true,
        doneAt: 1234,
        repeatDaily: true,
        seriesId: 'series-a',
      ),
      task(id: 'unfinished', repeatDaily: true, seriesId: 'series-a'),
      task(
        id: 'already-cancelled',
        repeatDaily: true,
        seriesId: 'series-a',
        cancelled: true,
      ),
      task(id: 'other-series', repeatDaily: true, seriesId: 'series-b'),
    ]);

    await repository.cancelUnfinishedSeries('series-a');

    final completed = repository.getById('completed')!;
    expect(completed.done, isTrue);
    expect(completed.doneAt, 1234);
    expect(completed.cancelled, isFalse);
    expect(completed.repeatDaily, isFalse);
    expect(completed.seriesId, isNull);

    final unfinished = repository.getById('unfinished')!;
    expect(unfinished.done, isFalse);
    expect(unfinished.doneAt, isNull);
    expect(unfinished.cancelled, isTrue);
    expect(unfinished.repeatDaily, isFalse);
    expect(unfinished.seriesId, isNull);

    final alreadyCancelled = repository.getById('already-cancelled')!;
    expect(alreadyCancelled.cancelled, isTrue);
    expect(alreadyCancelled.seriesId, isNull);

    final otherSeries = repository.getById('other-series')!;
    expect(otherSeries.repeatDaily, isTrue);
    expect(otherSeries.seriesId, 'series-b');
    expect(otherSeries.cancelled, isFalse);
  });
}
