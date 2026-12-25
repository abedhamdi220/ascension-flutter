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
    final values = <String, TaskModel>{for (final task in items) task.id: task};
    try {
      await _box.putAll(values);
    } catch (_) {
      await _box.deleteAll(values.keys.toList(growable: false));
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
    final previousById = <String, TaskModel>{
      for (final task in previous) task.id: task,
    };
    final nextById = <String, TaskModel>{
      for (final task in next) task.id: task,
    };

    // IDs are global across goals. Existing IDs from another goal must not be
    // silently overwritten by a replacement batch.
    for (final task in next) {
      final existing = _box.get(task.id);
      if (existing != null && existing.goalId != goalId) {
        throw StateError('Task ${task.id} belongs to another goal.');
      }
    }

    final obsoleteIds = previousById.keys
        .where((id) => !nextById.containsKey(id))
        .toList(growable: false);
    final introducedIds = nextById.keys
        .where((id) => !previousById.containsKey(id))
        .toList(growable: false);

    try {
      // Commit the replacement set in one Hive batch before cleaning old IDs.
      await _box.putAll(nextById);
      if (obsoleteIds.isNotEmpty) await _box.deleteAll(obsoleteIds);
    } catch (_) {
      // Best-effort rollback for ordinary write failures. A process kill cannot
      // run rollback; putAll minimizes the partial-write window, but Hive does
      // not provide a transaction spanning putAll + deleteAll.
      if (introducedIds.isNotEmpty) await _box.deleteAll(introducedIds);
      if (previousById.isNotEmpty) await _box.putAll(previousById);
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

    final updates = <String, TaskModel>{};
    for (final task in seriesTasks) {
      final isCompleted = task.done && !task.cancelled;
      updates[task.id] = TaskModel(
        id: task.id,
        goalId: task.goalId,
        title: task.title,
        dayKey: task.dayKey,
        done: isCompleted,
        doneAt: isCompleted ? task.doneAt : null,
        repeatDaily: false,
        seriesId: null,
        cancelled: !isCompleted,
      );
    }

    try {
      await _box.putAll(updates);
    } catch (_) {
      final original = <String, TaskModel>{
        for (final task in seriesTasks) task.id: task,
      };
      await _box.putAll(original);
      rethrow;
    }
  }

  Stream<void> watchChanges() => _box.watch().map<void>((_) {});
}
