import 'dart:async';

import 'package:hive_ce/hive.dart';
import 'package:life_game/core/constants/constants.dart';
import 'package:life_game/core/models/progress_model.dart';

class ProgressRepository {
  ProgressRepository(this._box);

  final Box<ProgressModel> _box;
  Future<void> _mutationTail = Future<void>.value();

  ProgressModel? getCurrent() => _box.get(Constants.singletonKey);

  Future<T> _serialize<T>(Future<T> Function() operation) {
    final completer = Completer<T>();
    _mutationTail = _mutationTail.then((_) async {
      try {
        completer.complete(await operation());
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });
    return completer.future;
  }


  Future<void> save(ProgressModel progress) =>
      _serialize(() => _box.put(Constants.singletonKey, progress));

  Future<ProgressModel> update({
    required ProgressModel fallback,
    required ProgressModel Function(ProgressModel current) transform,
  }) => _serialize(() async {
    final current = getCurrent() ?? fallback;
    final updated = transform(current);
    await _box.put(Constants.singletonKey, updated);
    return updated;
  });

  Stream<ProgressModel?> watchCurrent() =>
      _box.watch(key: Constants.singletonKey).map((_) => getCurrent());
}
