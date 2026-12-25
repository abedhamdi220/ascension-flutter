import 'dart:async';

import 'package:hive_ce/hive.dart';
import 'package:life_game/core/clock.dart';
import 'package:life_game/core/models/daily_rank_snapshot_model.dart';

class DailyRankSnapshotRepository {
  DailyRankSnapshotRepository(this._box);

  final Box<DailyRankSnapshotModel> _box;
  Future<void> _writeTail = Future<void>.value();

  Future<T> _serialize<T>(Future<T> Function() operation) {
    final completer = Completer<T>();
    _writeTail = _writeTail.then((_) async {
      try {
        completer.complete(await operation());
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });
    return completer.future;
  }

  DailyRankSnapshotModel? getByDay(String dayKey) => _box.get(dayKey);

  List<DailyRankSnapshotModel> getAll() =>
      List.unmodifiable(_box.values.toList());

  Future<void> save(DailyRankSnapshotModel snapshot) =>
      _serialize(() => _write(snapshot));

  Future<void> _write(DailyRankSnapshotModel snapshot) async {
    DayKey.parse(snapshot.dayKey);
    if (snapshot.epicMinSalesCents < 0) {
      throw ArgumentError.value(
        snapshot.epicMinSalesCents,
        'epicMinSalesCents',
        'Must be non-negative.',
      );
    }
    if (snapshot.legendaryMinHeartSkillXp < 0) {
      throw ArgumentError.value(
        snapshot.legendaryMinHeartSkillXp,
        'legendaryMinHeartSkillXp',
        'Must be non-negative.',
      );
    }
    await _box.put(snapshot.dayKey, snapshot);
  }

  /// Writes [snapshot] only when no snapshot exists yet for its dayKey.
  /// The read-and-write happen in the same serialized queue as normal saves,
  /// so a concurrent settings update cannot be overwritten by a stale first
  /// snapshot that was queued earlier.
  Future<bool> saveIfAbsent(DailyRankSnapshotModel snapshot) =>
      _serialize(() async {
        DayKey.parse(snapshot.dayKey);
        if (_box.containsKey(snapshot.dayKey)) return false;
        await _write(snapshot);
        return true;
      });

  Stream<void> watchChanges() => _box.watch().map((_) {});
}
