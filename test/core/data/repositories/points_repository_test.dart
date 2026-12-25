import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:life_game/core/constants/constants.dart';
import 'package:life_game/core/data/repositories/points_repository.dart';
import 'package:life_game/core/models/points_entry_model.dart';

void main() {
  late Directory tempDirectory;
  late Box<PointsEntryModel> box;
  late PointsRepository repository;

  setUp(() async {
    tempDirectory = await Directory.systemTemp.createTemp(
      'life-game-points-repository-',
    );
    Hive.init(tempDirectory.path);
    if (!Hive.isAdapterRegistered(HiveTypeIds.pointsEntry)) {
      Hive.registerAdapter(PointsEntryModelAdapter());
    }
    box = await Hive.openBox<PointsEntryModel>('points');
    repository = PointsRepository(box);
  });

  tearDown(() async {
    await Hive.close();
    await tempDirectory.delete(recursive: true);
  });

  PointsEntryModel entry({
    String dayKey = '2026-12-23',
    int at = 100,
    String sourceKey = 'skillSession',
    String? skillId = 'skill-1',
    int skillXp = 2,
    int characterXp = 3,
    int weight = 1,
  }) => PointsEntryModel(
    dayKey: dayKey,
    at: at,
    sourceKey: sourceKey,
    skillId: skillId,
    skillXp: skillXp,
    characterXp: characterXp,
    weight: weight,
  );

  test(
    'maintains totals and indexes by skill, day, and latest timestamp',
    () async {
      await repository.save(
        'first',
        entry(at: 100, skillXp: 2, characterXp: 3),
      );
      await repository.save(
        'second',
        entry(at: 200, skillXp: 4, characterXp: 5),
      );
      await repository.save(
        'other-day',
        entry(
          dayKey: '2026-12-22',
          at: 300,
          skillId: 'skill-2',
          characterXp: 7,
        ),
      );

      expect(repository.totalCharacterXp, 15);
      expect(repository.sumSkillXpForSkill('skill-1'), 6);
      expect(repository.sumSkillXpForSkill('skill-2'), 2);
      expect(repository.sumCharacterXpForDay('2026-12-23'), 8);
      expect(repository.sumCharacterXpForDay('2026-12-22'), 7);
      expect(repository.latestAt, 300);
      expect(repository.activeDayKeys, {'2026-12-22', '2026-12-23'});
      expect(repository.quarantinedEntryCount, 0);
    },
  );

  test(
    'ignores invalid persisted entries and exposes the quarantine count',
    () async {
      await box.put('valid', entry());
      await box.put('bad-day', entry(dayKey: '2026-02-30'));
      await box.put('bad-weight', entry(weight: 7));
      await box.put('unknown-source', entry(sourceKey: 'legacySource'));
      await box.put('missing-skill', entry(skillId: null, skillXp: 1));

      expect(repository.entries, hasLength(1));
      expect(repository.totalCharacterXp, 3);
      expect(repository.quarantinedEntryCount, 4);
    },
  );

  test('rejects invalid writes before persisting them', () async {
    await expectLater(repository.save(' ', entry()), throwsFormatException);
    await expectLater(
      repository.save('bad', entry(dayKey: '2026-02-30')),
      throwsFormatException,
    );
    await expectLater(
      repository.saveAll({'good': entry(), 'bad': entry(weight: 4)}),
      throwsFormatException,
    );

    expect(box.values, isEmpty);
  });

  test('saveAll persists a validated batch and rejects an empty key', () async {
    await repository.saveAll({
      'first': entry(at: 100),
      'second': entry(at: 200, skillId: 'skill-2'),
    });

    expect(repository.entries, hasLength(2));
    expect(repository.totalCharacterXp, 6);
    expect(repository.latestAt, 200);

    await expectLater(
      repository.saveAll({' ': entry(at: 300)}),
      throwsFormatException,
    );
    expect(repository.entries, hasLength(2));
  });

  test(
    'watchChanges invalidates cached aggregates for same-length overwrites',
    () async {
      await repository.save('same-key', entry(characterXp: 3));
      expect(repository.totalCharacterXp, 3);

      final nextChange = repository.watchChanges().first;
      await box.put('same-key', entry(characterXp: 9));
      await expectLater(nextChange, completion(isNull));

      expect(repository.totalCharacterXp, 9);
    },
  );

  test('entries and aggregate day keys cannot be mutated by callers', () async {
    await repository.save('first', entry());

    expect(() => repository.entries.clear(), throwsUnsupportedError);
    expect(
      () => repository.activeDayKeys.add('2026-12-24'),
      throwsUnsupportedError,
    );
  });
}
