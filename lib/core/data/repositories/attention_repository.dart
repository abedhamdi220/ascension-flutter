import 'package:hive_ce/hive.dart';
import 'package:life_game/core/enums/attention_event_enum.dart';
import 'package:life_game/core/models/attention_record_model.dart';

class AttentionRepository {
  AttentionRepository(this._box);

  final Box<AttentionRecordModel> _box;

  List<AttentionRecordModel> getAll() {
    final entries = _box.values
        .toList(growable: false)
        .asMap()
        .entries
        .toList();
    entries.sort((a, b) {
      final byTime = a.value.at.compareTo(b.value.at);
      return byTime != 0 ? byTime : a.key.compareTo(b.key);
    });
    return List.unmodifiable(entries.map((entry) => entry.value));
  }

  AttentionRecordModel? getLatest() {
    AttentionRecordModel? latest;

    for (final record in _box.values) {
      final currentLatest = latest;
      // Match getAll().last: when timestamps tie, the later value in Hive's
      // iteration order wins. No full list copy or sort is needed here.
      if (currentLatest == null || record.at >= currentLatest.at) {
        latest = record;
      }
    }

    return latest;
  }

  AttentionRecordModel? getByOperationKey(String key) {
    for (final record in _box.values) {
      if (record.operationKey == key) return record;
    }
    return null;
  }

  int recoverCountForDay(String dayKey) => _box.values
      .where(
        (record) =>
            record.dayKey == dayKey &&
            record.eventKey == AttentionEventEnum.recover.name,
      )
      .length;

  Future<void> save(AttentionRecordModel record) => _box.put(record.id, record);

  Stream<void> watchChanges() => _box.watch().map((_) {});
}
