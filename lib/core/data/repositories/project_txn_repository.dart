import 'package:hive_ce/hive.dart';
import 'package:life_game/core/models/project_txn_model.dart';

class ProjectTxnRepository {
  ProjectTxnRepository(this._box);

  final Box<ProjectTxnModel> _box;

  List<ProjectTxnModel> getAll() {
    final transactions = _box.values.toList();
    transactions.sort((a, b) {
      final byDate = b.at.compareTo(a.at);
      return byDate != 0 ? byDate : b.id.compareTo(a.id);
    });
    return List.unmodifiable(transactions);
  }

  List<ProjectTxnModel> getForProject(String projectId) => getAll()
      .where((transaction) => transaction.projectId == projectId)
      .toList(growable: false);


  Future<void> save(ProjectTxnModel transaction) {
    if (transaction.id.trim().isEmpty) {
      throw ArgumentError.value(
        transaction.id,
        'transaction.id',
        'must not be empty',
      );
    }
    if (transaction.projectId.trim().isEmpty) {
      throw ArgumentError.value(
        transaction.projectId,
        'transaction.projectId',
        'must not be empty',
      );
    }
    if (_box.containsKey(transaction.id)) {
      throw StateError('Transaction ${transaction.id} already exists.');
    }
    return _box.put(transaction.id, transaction);
  }

  Future<void> saveMany(Iterable<ProjectTxnModel> transactions) async {
    final entries = <String, ProjectTxnModel>{};
    for (final transaction in transactions) {
      if (transaction.id.trim().isEmpty) {
        throw ArgumentError.value(
          transaction.id,
          'transaction.id',
          'must not be empty',
        );
      }
      if (transaction.projectId.trim().isEmpty) {
        throw ArgumentError.value(
          transaction.projectId,
          'transaction.projectId',
          'must not be empty',
        );
      }
      entries[transaction.id] = transaction;
    }
    if (entries.isEmpty) return;
    await _box.putAll(entries);
  }

  Future<void> deleteMany(Iterable<String> ids) async {
    final validIds = ids.where((id) => id.trim().isNotEmpty).toList();
    if (validIds.isEmpty) return;
    await _box.deleteAll(validIds);
  }

  Stream<void> watchChanges() => _box.watch().map<void>((_) {});
}
