import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:life_game/core/constants/constants.dart';
import 'package:life_game/core/data/local/daily_rank_snapshot_hive_adapter.dart';
import 'package:life_game/core/data/repositories/daily_rank_snapshot_repository.dart';
import 'package:life_game/core/models/daily_rank_snapshot_model.dart';

void main() {
  late Directory tempDirectory;
  late Box<DailyRankSnapshotModel> box;
  late DailyRankSnapshotRepository repository;

  setUp(() async {
    tempDirectory = await Directory.systemTemp.createTemp(
      'life-game-daily-rank-snapshot-repo-',
    );
    Hive.init(tempDirectory.path);

    if (!Hive.isAdapterRegistered(HiveTypeIds.dailyRankSnapshot)) {
      Hive.registerAdapter(DailyRankSnapshotModelAdapter());
    }

    box = await Hive.openBox<DailyRankSnapshotModel>(
      BoxNames.dailyRankSnapshot,
    );
    repository = DailyRankSnapshotRepository(box);
  });

  tearDown(() async {
    await Hive.close();
    await tempDirectory.delete(recursive: true);
  });

  DailyRankSnapshotModel snapshot({
    String dayKey = '2026-12-20',
    int epicMinSalesCents = 500,
    int legendaryMinHeartSkillXp = 4,
    int recordedAt = 1000,
    int rulesVersion = DailyRankSnapshotModel.currentRulesVersion,
  }) => DailyRankSnapshotModel(
    dayKey: dayKey,
    epicMinSalesCents: epicMinSalesCents,
    legendaryMinHeartSkillXp: legendaryMinHeartSkillXp,
    recordedAt: recordedAt,
    rulesVersion: rulesVersion,
  );

  test('save and getByDay persist fields including rulesVersion', () async {
    final original = snapshot(rulesVersion: 2);
    await repository.save(original);

    final loaded = repository.getByDay('2026-12-20');
    expect(loaded, isNotNull);
    expect(loaded!.dayKey, '2026-12-20');
    expect(loaded.epicMinSalesCents, 500);
    expect(loaded.legendaryMinHeartSkillXp, 4);
    expect(loaded.recordedAt, 1000);
    expect(loaded.rulesVersion, 2);
  });

  test(
    'defaults rulesVersion to currentRulesVersion and preserves copyWith',
    () {
      const model = DailyRankSnapshotModel(
        dayKey: '2026-12-19',
        epicMinSalesCents: 300,
        legendaryMinHeartSkillXp: 2,
        recordedAt: 900,
      );
      expect(model.rulesVersion, DailyRankSnapshotModel.currentRulesVersion);

      final updated = model.copyWith(rulesVersion: 3);
      expect(updated.rulesVersion, 3);
      expect(updated.epicMinSalesCents, 300);
    },
  );

  test(
    'saveIfAbsent inserts once and does not overwrite existing day',
    () async {
      final first = snapshot(epicMinSalesCents: 500, rulesVersion: 1);
      final second = snapshot(epicMinSalesCents: 900, rulesVersion: 2);

      expect(await repository.saveIfAbsent(first), isTrue);
      expect(await repository.saveIfAbsent(second), isFalse);

      final loaded = repository.getByDay('2026-12-20');
      expect(loaded?.epicMinSalesCents, 500);
      expect(loaded?.rulesVersion, 1);
    },
  );

  test('save rejects invalid dayKey and negative thresholds', () async {
    await expectLater(
      () => repository.save(snapshot(dayKey: 'invalid-date')),
      throwsA(isA<FormatException>()),
    );
    await expectLater(
      () => repository.save(snapshot(epicMinSalesCents: -1)),
      throwsA(isA<ArgumentError>()),
    );
    await expectLater(
      () => repository.save(snapshot(legendaryMinHeartSkillXp: -1)),
      throwsA(isA<ArgumentError>()),
    );
  });

  test(
    'concurrent first snapshot and settings update preserve the newer value',
    () async {
      final firstSnapshot = snapshot(
        epicMinSalesCents: 500,
        legendaryMinHeartSkillXp: 4,
        recordedAt: 1000,
      );
      final settingsUpdate = snapshot(
        epicMinSalesCents: 2400,
        legendaryMinHeartSkillXp: 12,
        recordedAt: 2000,
      );

      final results = await Future.wait([
        repository.saveIfAbsent(firstSnapshot),
        repository.save(settingsUpdate).then((_) => true),
      ]);

      expect(results, [true, true]);
      final saved = repository.getByDay('2026-12-20');
      expect(saved?.epicMinSalesCents, 2400);
      expect(saved?.legendaryMinHeartSkillXp, 12);
      expect(saved?.recordedAt, 2000);
    },
  );
}
