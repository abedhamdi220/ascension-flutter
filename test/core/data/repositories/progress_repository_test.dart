import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:life_game/core/constants/constants.dart';
import 'package:life_game/core/data/repositories/progress_repository.dart';
import 'package:life_game/core/models/progress_model.dart';

void main() {
  late Directory tempDirectory;
  late Box<ProgressModel> box;
  late ProgressRepository repository;

  setUp(() async {
    tempDirectory = await Directory.systemTemp.createTemp(
      'life-game-progress-',
    );
    Hive.init(tempDirectory.path);
    if (!Hive.isAdapterRegistered(HiveTypeIds.progress)) {
      Hive.registerAdapter(ProgressModelAdapter());
    }
    box = await Hive.openBox<ProgressModel>(BoxNames.progress);
    repository = ProgressRepository(box);
    await repository.save(
      const ProgressModel(totalCharacterXp: 0, attention: 100, lastKnownAt: 1),
    );
  });

  tearDown(() async {
    await Hive.close();
    await tempDirectory.delete(recursive: true);
  });

  test('concurrent XP and attention mutations preserve both fields', () async {
    const fallback = ProgressModel(
      totalCharacterXp: 0,
      attention: 100,
      lastKnownAt: 1,
    );

    await Future.wait([
      repository.update(
        fallback: fallback,
        transform: (current) => current.copyWith(attention: 57.5),
      ),
      repository.update(
        fallback: fallback,
        transform: (current) => current.copyWith(totalCharacterXp: 1200),
      ),
    ]);

    final persisted = repository.getCurrent();
    expect(persisted?.attention, 57.5);
    expect(persisted?.totalCharacterXp, 1200);
  });
}
