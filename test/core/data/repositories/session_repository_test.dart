import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:life_game/core/constants/constants.dart';
import 'package:life_game/core/data/repositories/session_repository.dart';
import 'package:life_game/core/models/session_model.dart';

void main() {
  late Directory tempDirectory;
  late Box<SessionModel> box;
  late SessionRepository repository;

  setUp(() async {
    tempDirectory = await Directory.systemTemp.createTemp(
      'life-game-session-repository-',
    );
    Hive.init(tempDirectory.path);
    if (!Hive.isAdapterRegistered(HiveTypeIds.session)) {
      Hive.registerAdapter(SessionModelAdapter());
    }
    box = await Hive.openBox<SessionModel>('sessions');
    repository = SessionRepository(box);
  });

  tearDown(() async {
    await Hive.close();
    await tempDirectory.delete(recursive: true);
  });

  SessionModel session({
    required String id,
    String skillId = 'skill-1',
    int endedAt = 100,
    String dayKey = '2026-12-23',
    int skillXp = 2,
    int weight = 1,
  }) => SessionModel(
    id: id,
    skillId: skillId,
    dayKey: dayKey,
    startedAt: endedAt - 60,
    endedAt: endedAt,
    activeSeconds: 60,
    weight: weight,
    skillXp: skillXp,
    characterXp: skillXp,
  );

  test('indexes skill history newest first and finds sessions by ID', () async {
    await repository.save(session(id: 'old', endedAt: 100));
    await repository.save(session(id: 'new', endedAt: 200));
    await repository.save(
      session(id: 'other', skillId: 'skill-2', endedAt: 300),
    );

    expect(repository.getById('new')?.endedAt, 200);
    expect(repository.getForSkill('skill-1').map((item) => item.id), [
      'new',
      'old',
    ]);
    expect(repository.getAll(), hasLength(3));
  });

  test(
    'counts only weighted sessions that actually awarded skill XP',
    () async {
      await repository.save(session(id: 'base-weight', weight: 1, skillXp: 2));
      await repository.save(session(id: 'weighted-one', weight: 2, skillXp: 2));
      await repository.save(session(id: 'weighted-two', weight: 3, skillXp: 1));
      await repository.save(session(id: 'no-xp', weight: 3, skillXp: 0));
      await repository.save(
        session(id: 'other-day', weight: 3, dayKey: '2026-12-22'),
      );

      expect(
        repository.countWeightedSessionsForSkillOnDay('skill-1', '2026-12-23'),
        2,
      );
      expect(
        repository.countWeightedSessionsForSkillOnDay('skill-1', '2026-12-22'),
        1,
      );
      expect(
        repository.countWeightedSessionsForSkillOnDay('skill-2', '2026-12-23'),
        0,
      );
    },
  );

  test(
    'watchChanges invalidates the cache after a same-length update',
    () async {
      await repository.save(session(id: 'session', endedAt: 100));
      expect(repository.getById('session')?.endedAt, 100);

      final nextChange = repository.watchChanges().first;
      await box.put('session', session(id: 'session', endedAt: 500));
      await expectLater(nextChange, completion(isNull));

      expect(repository.getById('session')?.endedAt, 500);
    },
  );

  test('getAll and per-skill histories are immutable', () async {
    await repository.save(session(id: 'one'));

    expect(() => repository.getAll().clear(), throwsUnsupportedError);
    expect(
      () => repository.getForSkill('skill-1').clear(),
      throwsUnsupportedError,
    );
  });
}
