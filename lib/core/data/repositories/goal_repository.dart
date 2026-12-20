import 'package:hive_ce/hive.dart';
import 'package:life_game/core/models/goal_model.dart';

class GoalRepository {
  GoalRepository(this._box);

  final Box<GoalModel> _box;

  List<GoalModel> getAll() => List.unmodifiable(_box.values);

  GoalModel? getById(String id) => _box.get(id);

  Future<void> insert(GoalModel goal) async {
    if (goal.id.trim().isEmpty) throw ArgumentError.value(goal.id, 'goal.id');
    if (_box.containsKey(goal.id)) {
      throw StateError('Goal ${goal.id} already exists.');
    }
    await _box.put(goal.id, goal);
  }

  Future<void> update(GoalModel goal) async {
    if (!_box.containsKey(goal.id)) {
      throw StateError('Goal ${goal.id} does not exist.');
    }
    await _box.put(goal.id, goal);
  }

  Future<void> delete(String id) => _box.delete(id);

  Stream<void> watchChanges() => _box.watch().map<void>((_) {});
}
