import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:life_game/core/constants/constants.dart';
import 'package:life_game/core/data/repositories/skill_repository.dart';
import 'package:life_game/core/enums/skill_kind_enum.dart';
import 'package:life_game/core/models/skill_model.dart';

void main() {
  late Directory tempDirectory;
  late Box<SkillModel> box;
  late SkillRepository repository;

  setUp(() async {
    tempDirectory = await Directory.systemTemp.createTemp(
      'life-game-skill-repository-',
    );
    Hive.init(tempDirectory.path);
    if (!Hive.isAdapterRegistered(HiveTypeIds.skill)) {
      Hive.registerAdapter(SkillModelAdapter());
    }
    box = await Hive.openBox<SkillModel>('skills');
    repository = SkillRepository(box);
  });

  tearDown(() async {
    await Hive.close();
    await tempDirectory.delete(recursive: true);
  });

  SkillModel skill({
    required String id,
    SkillKindEnum kind = SkillKindEnum.foundation,
    String? parentId,
    String? characteristicId,
    String? systemKey,
    int order = 0,
    String name = 'Skill',
  }) => SkillModel.fromKind(
    id: id,
    kind: kind,
    name: name,
    order: order,
    remainderSeconds: 0,
    customActivities: const [],
    createdAt: 100,
    parentSkillId: parentId,
    characteristicId: characteristicId,
    systemKey: systemKey,
  );

  test(
    'indexes roots, children, characteristic groups, and system keys',
    () async {
      await repository.save(
        skill(id: 'root', order: 0, systemKey: 'muscles', name: 'Muscles'),
      );
      await repository.save(
        skill(
          id: 'child-b',
          parentId: 'root',
          characteristicId: 'characteristic-1',
          order: 2,
        ),
      );
      await repository.save(
        skill(
          id: 'child-a',
          parentId: 'root',
          characteristicId: 'characteristic-1',
          order: 1,
        ),
      );
      await repository.save(
        skill(
          id: 'profession-skill',
          kind: SkillKindEnum.profession,
          characteristicId: 'characteristic-1',
          order: 3,
        ),
      );

      expect(repository.getFoundationRoots().map((item) => item.id), ['root']);
      expect(repository.getBySystemKey('muscles')?.id, 'root');
      expect(repository.getChildren('root').map((item) => item.id), [
        'child-a',
        'child-b',
      ]);
      expect(
        repository
            .getByCharacteristic('characteristic-1')
            .map((item) => item.id),
        ['child-a', 'child-b', 'profession-skill'],
      );
    },
  );

  test('invalidates its index when an existing skill is updated', () async {
    await repository.save(skill(id: 'root', name: 'Original'));
    expect(repository.getById('root')?.name, 'Original');

    await repository.save(skill(id: 'root', name: 'Updated'));

    expect(repository.getAll(), hasLength(1));
    expect(repository.getById('root')?.name, 'Updated');
  });

  test(
    'watchChanges invalidates index after an external same-length overwrite',
    () async {
      await repository.save(skill(id: 'root', name: 'Before'));
      expect(repository.getAll().single.name, 'Before');

      final nextChange = repository.watchChanges().first;
      await box.put('root', skill(id: 'root', name: 'After'));
      await expectLater(nextChange, completion(isNull));

      expect(repository.getAll().single.name, 'After');
    },
  );

  test(
    'unknown persisted skill kinds are quarantined from indexed reads',
    () async {
      await repository.save(skill(id: 'valid'));
      await box.put(
        'legacy',
        const SkillModel(
          id: 'legacy',
          kindKey: 'retired-kind',
          name: 'Legacy',
          order: 1,
          remainderSeconds: 0,
          customActivities: [],
          createdAt: 100,
        ),
      );

      expect(repository.getAll().map((item) => item.id), ['valid']);
      expect(repository.getById('legacy'), isNull);
      await expectLater(
        repository.save(
          const SkillModel(
            id: 'invalid-write',
            kindKey: 'retired-kind',
            name: 'Invalid',
            order: 2,
            remainderSeconds: 0,
            customActivities: [],
            createdAt: 100,
          ),
        ),
        throwsFormatException,
      );
    },
  );

  test(
    'bulk delete invalidates the cached tree and empty delete is harmless',
    () async {
      await repository.save(skill(id: 'root'));
      await repository.save(skill(id: 'child', parentId: 'root'));
      expect(repository.getAll(), hasLength(2));

      await repository.deleteMany(['child', 'missing', '']);
      expect(repository.getChildren('root'), isEmpty);
      expect(repository.getAll().map((item) => item.id), ['root']);

      await repository.deleteMany(const []);
      expect(repository.getAll(), hasLength(1));
    },
  );
}
