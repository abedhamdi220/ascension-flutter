import 'package:hive_ce/hive.dart';
import 'package:life_game/core/models/task_model.dart';

class TaskRepository {
  TaskRepository(this._box);

  final Box<TaskModel> _box;

  List<TaskModel> getAll() => List.unmodifiable(_box.values);

  TaskModel? getById(String id) => _box.get(id);

  List<TaskModel> getForGoal(String goalId) {
    final result = _box.values.where((task) => task.goalId == goalId).toList();
    result.sort((a, b) {
      final day = a.dayKey.compareTo(b.dayKey);
      return day != 0 ? day : a.id.compareTo(b.id);
    });
    return List.unmodifiable(result);
  }

  Future<void> insertAll(Iterable<TaskModel> tasks) async {
    final items = tasks.toList(growable: false);
    final seen = <String>{};
    for (final task in items) {
      if (task.id.trim().isEmpty ||
          !seen.add(task.id) ||
          _box.containsKey(task.id)) {
        throw StateError('A task ID is empty or already exists: ${task.id}');
      }
    }
    final written = <String>[];
    try {
      for (final task in items) {
        written.add(task.id);
        await _box.put(task.id, task);
      }
    } catch (_) {
      await _box.deleteAll(written);
      rethrow;
    }
  }

  Future<void> update(TaskModel task) async {
    if (!_box.containsKey(task.id)) {
      throw StateError('Task ${task.id} does not exist.');
    }
    await _box.put(task.id, task);
  }

  Future<void> replaceForGoal(
    String goalId,
    Iterable<TaskModel> replacement,
  ) async {
    final next = replacement.toList(growable: false);
    final seen = <String>{};
    for (final task in next) {
      if (task.goalId != goalId ||
          task.id.trim().isEmpty ||
          !seen.add(task.id)) {
        throw StateError('Invalid replacement task set for goal $goalId.');
      }
    }

    final previous = getForGoal(goalId);
    try {
      await deleteForGoal(goalId);
      await insertAll(next);
    } catch (_) {
      await deleteForGoal(goalId);
      for (final task in previous) {
        await _box.put(task.id, task);
      }
      rethrow;
    }
  }

  Future<void> delete(String id) => _box.delete(id);

  Future<void> cancelTask(String id) async {
    final task = _box.get(id);
    if (task == null) return;
    if (task.done && !task.cancelled) {
      throw StateError('A completed task cannot be cancelled.');
    }
    await _box.put(
      id,
      TaskModel(
        id: task.id,
        goalId: task.goalId,
        title: task.title,
        dayKey: task.dayKey,
        done: false,
        doneAt: null,
        repeatDaily: false,
        seriesId: null,
        cancelled: true,
      ),
    );
  }

  Future<void> cancelDailyInstance(String id) async {
    final task = _box.get(id);
    if (task == null) return;
    if (task.done && !task.cancelled) {
      throw StateError('A completed task cannot be cancelled.');
    }
    if (!task.repeatDaily || task.seriesId == null) {
      await cancelTask(id);
      return;
    }
    await _box.put(id, task.copyWith(cancelled: true));
  }

  Future<void> deleteForGoal(String goalId) async {
    final keys = _box.values
        .where((task) => task.goalId == goalId)
        .map((task) => task.id)
        .toList(growable: false);
    await _box.deleteAll(keys);
  }

  Future<void> cancelUnfinishedSeries(String seriesId) async {
    final seriesTasks = _box.values
        .where((task) => task.seriesId == seriesId)
        .toList(growable: false);

    try {
      for (final task in seriesTasks) {
        final isCompleted = task.done && !task.cancelled;
        await _box.put(
          task.id,
          TaskModel(
            id: task.id,
            goalId: task.goalId,
            title: task.title,
            dayKey: task.dayKey,
            done: isCompleted,
            doneAt: isCompleted ? task.doneAt : null,
            repeatDaily: false,
            seriesId: null,
            cancelled: !isCompleted,
          ),
        );
      }
    } catch (_) {
      for (final task in seriesTasks) {
        await _box.put(task.id, task);
      }
      rethrow;
    }
  }

  Stream<void> watchChanges() => _box.watch().map<void>((_) {});
}
