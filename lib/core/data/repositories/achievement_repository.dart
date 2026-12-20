import 'dart:async';

import 'package:hive_ce/hive.dart';
import 'package:life_game/core/models/achievement_model.dart';

class AchievementRepository {
  AchievementRepository(this._box);

  final Box<AchievementModel> _box;
  Future<void> _mutationTail = Future<void>.value();

  AchievementModel? getByKey(String key) => _box.get(key);

  List<AchievementModel> getAll() => List.unmodifiable(_box.values);

  Future<bool> unlockIfAbsent({required String key, required int unlockedAt}) {
    final cleanKey = key.trim();
    if (cleanKey.isEmpty) throw ArgumentError.value(key, 'key');
    if (unlockedAt <= 0) throw ArgumentError.value(unlockedAt, 'unlockedAt');
    final completer = Completer<bool>();
    _mutationTail = _mutationTail.then((_) async {
      try {
        if (_box.containsKey(cleanKey)) {
          completer.complete(false);
          return;
        }
        await _box.put(
          cleanKey,
          AchievementModel(key: cleanKey, unlockedAt: unlockedAt),
        );
        completer.complete(true);
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });
    return completer.future;
  }

  Stream<void> watchChanges() => _box.watch().map<void>((_) {});
}
