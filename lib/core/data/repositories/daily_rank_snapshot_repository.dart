import 'package:hive_ce/hive.dart';
import 'package:life_game/core/clock.dart';
import 'package:life_game/core/models/daily_rank_snapshot_model.dart';

class DailyRankSnapshotRepository {
  DailyRankSnapshotRepository(this._box);

  final Box<DailyRankSnapshotModel> _box;

  DailyRankSnapshotModel? getByDay(String dayKey) => _box.get(dayKey);

  List<DailyRankSnapshotModel> getAll() =>
      List.unmodifiable(_box.values.toList());

  Future<void> save(DailyRankSnapshotModel snapshot) {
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
    return _box.put(snapshot.dayKey, snapshot);
  }

  /// Writes [snapshot] only when no snapshot exists yet for its dayKey,
  /// preventing accidental overwrites of historical day requirements.
  Future<bool> saveIfAbsent(DailyRankSnapshotModel snapshot) async {
    DayKey.parse(snapshot.dayKey);
    if (_box.containsKey(snapshot.dayKey)) return false;
    await save(snapshot);
    return true;
  }

  Stream<void> watchChanges() => _box.watch().map((_) {});
}
