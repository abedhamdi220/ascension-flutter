import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:life_game/core/clock.dart';
import 'package:life_game/core/constants/constants.dart';
import 'package:life_game/core/data/repositories/characteristic_repository.dart';
import 'package:life_game/core/data/repositories/points_repository.dart';
import 'package:life_game/core/data/repositories/progress_repository.dart';
import 'package:life_game/core/data/repositories/profession_repository.dart';
import 'package:life_game/core/data/repositories/skill_repository.dart';
import 'package:life_game/core/enums/points_source_enum.dart';
import 'package:life_game/core/enums/skill_kind_enum.dart';
import 'package:life_game/core/id_generator.dart';
import 'package:life_game/core/models/characteristic_model.dart';
import 'package:life_game/core/models/points_entry_model.dart';
import 'package:life_game/core/models/progress_model.dart';
import 'package:life_game/core/models/profession_model.dart';
import 'package:life_game/core/models/skill_model.dart';
import 'package:life_game/core/services/skill_session_deletion_guard.dart';
import 'package:life_game/core/services/points_service.dart';
import 'package:life_game/features/foundation/presentation/controllers/foundation_controller.dart';
import 'package:life_game/features/profession/presentation/controllers/profession_controller.dart';

void main() {
  late Directory tempDirectory;
  late Box<SkillModel> skillBox;
  late Box<ProfessionModel> professionBox;
  late Box<CharacteristicModel> characteristicBox;
  late Box<PointsEntryModel> pointsBox;
  late Box<ProgressModel> progressBox;
  late _FaultInjectingSkillRepository skillRepository;
  late _FaultInjectingCharacteristicRepository characteristicRepository;
  late ProfessionRepository professionRepository;
  late PointsRepository pointsRepository;
  late _FakeSkillSessionDeletionGuard sessionGuard;
  late GuardedClock clock;
  late FoundationController foundationController;
  late ProfessionController professionController;

  setUp(() async {
    tempDirectory = await Directory.systemTemp.createTemp(
      'life-game-skill-tree-',
    );
    Hive.init(tempDirectory.path);
    _registerAdapter<SkillModel>(HiveTypeIds.skill, SkillModelAdapter());
    _registerAdapter<ProfessionModel>(
      HiveTypeIds.profession,
      ProfessionModelAdapter(),
    );
    _registerAdapter<CharacteristicModel>(
      HiveTypeIds.characteristic,
      CharacteristicModelAdapter(),
    );
    _registerAdapter<PointsEntryModel>(
      HiveTypeIds.pointsEntry,
      PointsEntryModelAdapter(),
    );
    _registerAdapter<ProgressModel>(
      HiveTypeIds.progress,
      ProgressModelAdapter(),
    );

    skillBox = await Hive.openBox<SkillModel>('skillBox');
    professionBox = await Hive.openBox<ProfessionModel>('professionBox');
    characteristicBox = await Hive.openBox<CharacteristicModel>(
      'characteristicBox',
    );
    pointsBox = await Hive.openBox<PointsEntryModel>('ledgerBox');
    progressBox = await Hive.openBox<ProgressModel>('progressBox');

    skillRepository = _FaultInjectingSkillRepository(skillBox);
    characteristicRepository = _FaultInjectingCharacteristicRepository(
      characteristicBox,
    );
    professionRepository = ProfessionRepository(professionBox);
    pointsRepository = PointsRepository(pointsBox);
    final progressRepository = ProgressRepository(progressBox);
    sessionGuard = _FakeSkillSessionDeletionGuard();
    clock = GuardedClock(ManualClock(DateTime(2026, 12, 12, 10)));
    final ids = IdGenerator(clock: clock, random: Random(13));
    final pointsService = PointsService(
      progressRepository: progressRepository,
      pointsRepository: pointsRepository,
      clock: clock,
    );

    foundationController = FoundationController(
      skillRepository: skillRepository,
      pointsRepository: pointsRepository,
      pointsService: pointsService,
      sessionGuard: sessionGuard,
      idGenerator: ids,
      clock: clock,
    );
    professionController = ProfessionController(
      professionRepository: professionRepository,
      characteristicRepository: characteristicRepository,
      skillRepository: skillRepository,
      pointsRepository: pointsRepository,
      sessionGuard: sessionGuard,
      idGenerator: ids,
      clock: clock,
    );
  });

  tearDown(() async {
    foundationController.dispose();
    professionController.dispose();
    await Future<void>.delayed(Duration.zero);
    await Hive.close();
    await tempDirectory.delete(recursive: true);
  });

  SkillModel foundationRoot() => SkillModel.fromKind(
    id: 'foundation-muscles',
    kind: SkillKindEnum.foundation,
    systemKey: 'muscles',
    name: 'Muscles',
    order: 0,
    remainderSeconds: 0,
    customActivities: const [],
    createdAt: 1,
  );

  test('Foundation exposes only direct children of the same kind', () async {
    final root = foundationRoot();
    await skillRepository.save(root);

    final directChild = SkillModel.fromKind(
      id: 'foundation-direct-child',
      kind: SkillKindEnum.foundation,
      name: 'Push strength',
      order: 0,
      remainderSeconds: 0,
      customActivities: const [],
      createdAt: 2,
      parentSkillId: root.id,
    );
    final otherCharacteristicChild = SkillModel.fromKind(
      id: 'foundation-other-characteristic',
      kind: SkillKindEnum.foundation,
      name: 'Different branch',
      order: 1,
      remainderSeconds: 0,
      customActivities: const [],
      createdAt: 3,
      characteristicId: 'different-characteristic',
      parentSkillId: root.id,
    );
    final otherKindChild = SkillModel.fromKind(
      id: 'profession-child-under-foundation',
      kind: SkillKindEnum.profession,
      name: 'Invalid cross-kind child',
      order: 2,
      remainderSeconds: 0,
      customActivities: const [],
      createdAt: 4,
      parentSkillId: root.id,
    );
    await skillRepository.saveMany([
      directChild,
      otherCharacteristicChild,
      otherKindChild,
    ]);

    expect(foundationController.childrenOf(root.id).map((skill) => skill.id), [
      directChild.id,
    ]);
  });

  test('Foundation skill point awards one skill XP', () async {
    await skillRepository.save(foundationRoot());

    final result = await foundationController.addSkillPoint(
      'foundation-muscles',
    );

    expect(result.isDuplicate, isFalse);
    expect(pointsRepository.sumSkillXpForSkill('foundation-muscles'), 1);
  });

  test('Foundation trims names and keeps custom activities case-insensitively unique', () async {
    await skillRepository.save(foundationRoot());
    final child = await foundationController.addSubskill(
      rootSkillId: 'foundation-muscles',
      name: '  Push strength  ',
    );

    await foundationController.addActivity(
      skillId: child.id,
      activity: '  Mobility flow  ',
    );
    await foundationController.addActivity(
      skillId: child.id,
      activity: 'mobility FLOW',
    );
    await foundationController.renameSkill(
      skillId: child.id,
      name: '  Upper-body strength  ',
    );

    final saved = skillRepository.getById(child.id)!;
    expect(saved.name, 'Upper-body strength');
    expect(saved.customActivities, ['Mobility flow']);
  });

  test(
    'Foundation does not allow fixed root skills to be renamed or deleted',
    () async {
      final root = foundationRoot();
      await skillRepository.save(root);

      await expectLater(
        foundationController.renameSkill(skillId: root.id, name: 'Renamed'),
        throwsA(isA<StateError>()),
      );
      await expectLater(
        foundationController.deleteSubskill(root.id),
        throwsA(isA<StateError>()),
      );

      expect(skillRepository.getById(root.id), isNotNull);
    },
  );

  test(
    'Foundation refuses to delete a branch used by the active session',
    () async {
      await skillRepository.save(foundationRoot());
      final child = await foundationController.addSubskill(
        rootSkillId: 'foundation-muscles',
        name: 'Push strength',
      );
      final grandchild = SkillModel.fromKind(
        id: 'active-foundation-descendant',
        kind: SkillKindEnum.foundation,
        name: 'Advanced push strength',
        order: 0,
        remainderSeconds: 0,
        customActivities: const [],
        createdAt: 2,
        parentSkillId: child.id,
      );
      await skillRepository.save(grandchild);
      sessionGuard.activeSkillId = grandchild.id;

      await expectLater(
        foundationController.deleteSubskill(child.id),
        throwsA(isA<StateError>()),
      );

      expect(skillRepository.getById(child.id), isNotNull);
      expect(skillRepository.getById(grandchild.id), isNotNull);
    },
  );

  test(
    'Foundation restores the full branch when a batch delete fails after write',
    () async {
      await skillRepository.save(foundationRoot());
      final child = await foundationController.addSubskill(
        rootSkillId: 'foundation-muscles',
        name: 'Strength',
      );
      final grandchild = SkillModel.fromKind(
        id: 'grandchild',
        kind: SkillKindEnum.foundation,
        name: 'Grip strength',
        order: 0,
        remainderSeconds: 0,
        customActivities: const [],
        createdAt: 2,
        parentSkillId: child.id,
      );
      await skillRepository.save(grandchild);
      skillRepository.failOnceAfterDelete = true;

      await expectLater(
        foundationController.deleteSubskill(child.id),
        throwsA(isA<StateError>()),
      );

      expect(skillRepository.getById(child.id), isNotNull);
      expect(skillRepository.getById(grandchild.id), isNotNull);
    },
  );

  test(
    'custom profession starts without preset characteristics or skills',
    () async {
      await professionController.createCustomProfession('Independent Designer');

      expect(professionController.profession?.name, 'Independent Designer');
      expect(professionController.characteristics, isEmpty);
      expect(skillRepository.getAll(), isEmpty);
    },
  );

  test('preset initialization resumes after a characteristic write fails after persistence', () async {
    characteristicRepository.failOnceAfterSave = true;

    await expectLater(
      professionController.createFromPreset('tour_guide'),
      throwsA(isA<StateError>()),
    );

    await professionController.ensureCurrentPresetTree();

    final profession = professionRepository.getCurrent();
    expect(profession?.presetTreeInitialized, isTrue);
    expect(
      characteristicRepository.getByProfession(profession!.id),
      hasLength(2),
    );
    expect(
      skillRepository.getAll().where(
        (skill) => skill.kind == SkillKindEnum.profession,
      ),
      hasLength(16),
    );
  });

  test(
    'renaming an incomplete preset first completes its recoverable tree',
    () async {
      skillRepository.failOnceAfterSave = true;

      await expectLater(
        professionController.createFromPreset('tour_guide'),
        throwsA(isA<StateError>()),
      );

      await professionController.renameProfession('Custom Tour Guide');

      final profession = professionRepository.getCurrent();
      expect(profession?.name, 'Custom Tour Guide');
      expect(profession?.presetKey, isNull);
      expect(profession?.presetTreeInitialized, isTrue);
      expect(
        characteristicRepository.getByProfession(profession!.id),
        hasLength(2),
      );
      expect(
        skillRepository.getAll().where(
          (skill) => skill.kind == SkillKindEnum.profession,
        ),
        hasLength(16),
      );
    },
  );

  test(
    'preset recovery reuses renamed records instead of creating duplicates',
    () async {
      skillRepository.failOnceAfterSave = true;

      await expectLater(
        professionController.createFromPreset('tour_guide'),
        throwsA(isA<StateError>()),
      );

      final characteristic = characteristicRepository
          .getByProfession(professionRepository.getCurrent()!.id)
          .single;
      await professionController.renameCharacteristic(
        characteristic.id,
        'Custom Communication',
      );
      final firstSkill = skillRepository
          .getByCharacteristic(characteristic.id)
          .single;
      await professionController.renameSkill(firstSkill.id, 'Custom Story');

      await professionController.ensureCurrentPresetTree();

      final restoredCharacteristics = characteristicRepository.getByProfession(
        professionRepository.getCurrent()!.id,
      );
      expect(restoredCharacteristics, hasLength(2));
      expect(
        restoredCharacteristics
            .singleWhere((item) => item.id == characteristic.id)
            .name,
        'Custom Communication',
      );
      expect(
        skillRepository.getAll().where(
          (skill) => skill.kind == SkillKindEnum.profession,
        ),
        hasLength(16),
      );
      expect(skillRepository.getById(firstSkill.id)?.name, 'Custom Story');
    },
  );

  test(
    'preset initialization resumes after a skill write fails after persistence',
    () async {
      skillRepository.failOnceAfterSave = true;

      await expectLater(
        professionController.createFromPreset('tour_guide'),
        throwsA(isA<StateError>()),
      );
      expect(professionRepository.getCurrent()?.presetTreeInitialized, isFalse);

      await professionController.ensureCurrentPresetTree();

      final profession = professionRepository.getCurrent();
      expect(profession, isNotNull);
      expect(profession!.presetTreeInitialized, isTrue);
      final characteristics = characteristicRepository.getByProfession(
        profession.id,
      );
      expect(characteristics, hasLength(2));
      for (final characteristic in characteristics) {
        final roots = skillRepository
            .getByCharacteristic(characteristic.id)
            .where(
              (skill) =>
                  skill.kind == SkillKindEnum.profession &&
                  skill.parentSkillId == null,
            )
            .toList();
        expect(roots, hasLength(5));
      }
      expect(
        skillRepository
            .getAll()
            .where((skill) => skill.kind == SkillKindEnum.profession)
            .length,
        16,
      );
    },
  );

  test('profession tree levels unlock at root levels 5, 10, and 20', () async {
    await professionController.createCustomProfession('Developer');
    final characteristic = await professionController.addCharacteristic(
      'Engineering',
    );
    final root = await professionController.addSkill(
      characteristicId: characteristic.id,
      name: 'Architecture',
    );

    await expectLater(
      professionController.addTreeNode(
        parentSkillId: root.id,
        name: 'Advanced Architecture',
      ),
      throwsA(isA<StateError>()),
    );

    await _saveSkillXp(pointsRepository, root.id, 1000, 'xp-level-5');
    final depthOne = await professionController.addTreeNode(
      parentSkillId: root.id,
      name: 'Advanced Architecture',
    );
    await expectLater(
      professionController.addTreeNode(
        parentSkillId: depthOne.id,
        name: 'Historical Architecture',
      ),
      throwsA(isA<StateError>()),
    );

    await _saveSkillXp(pointsRepository, root.id, 3500, 'xp-level-10');
    final depthTwo = await professionController.addTreeNode(
      parentSkillId: depthOne.id,
      name: 'Historical Architecture',
    );

    await _saveSkillXp(pointsRepository, root.id, 14500, 'xp-level-20');
    final depthThree = await professionController.addTreeNode(
      parentSkillId: depthTwo.id,
      name: 'Professional Architecture',
    );

    expect(depthOne.parentSkillId, root.id);
    expect(depthTwo.parentSkillId, depthOne.id);
    expect(depthThree.parentSkillId, depthTwo.id);
  });

  test('deleting a profession skill never deletes its XP history', () async {
    await professionController.createCustomProfession('Designer');
    final characteristic = await professionController.addCharacteristic(
      'Visual Design',
    );
    final skill = await professionController.addSkill(
      characteristicId: characteristic.id,
      name: 'Typography',
    );
    await _saveSkillXp(pointsRepository, skill.id, 1200, 'xp-history');

    await professionController.deleteSkill(skill.id);

    expect(skillRepository.getById(skill.id), isNull);
    expect(pointsRepository.sumSkillXpForSkill(skill.id), 1200);
  });

  test('Profession refuses to delete an active skill session', () async {
    await professionController.createCustomProfession('Designer');
    final characteristic = await professionController.addCharacteristic(
      'Visual Design',
    );
    final skill = await professionController.addSkill(
      characteristicId: characteristic.id,
      name: 'Typography',
    );
    final child = SkillModel.fromKind(
      id: 'active-profession-child',
      kind: SkillKindEnum.profession,
      name: 'Advanced Typography',
      order: 0,
      remainderSeconds: 0,
      customActivities: const [],
      createdAt: 2,
      characteristicId: characteristic.id,
      parentSkillId: skill.id,
    );
    await skillRepository.save(child);
    sessionGuard.activeSkillId = child.id;

    await expectLater(
      professionController.deleteSkill(skill.id),
      throwsA(isA<StateError>()),
    );
    expect(skillRepository.getById(skill.id), isNotNull);
    expect(skillRepository.getById(child.id), isNotNull);
  });

  test('Profession restores characteristic and its skills when second-box delete fails', () async {
    await professionController.createCustomProfession('Designer');
    final characteristic = await professionController.addCharacteristic(
      'Visual Design',
    );
    final skill = await professionController.addSkill(
      characteristicId: characteristic.id,
      name: 'Typography',
    );
    characteristicRepository.failOnceAfterDelete = true;

    await expectLater(
      professionController.deleteCharacteristic(characteristic.id),
      throwsA(isA<StateError>()),
    );

    expect(characteristicRepository.getById(characteristic.id), isNotNull);
    expect(skillRepository.getById(skill.id), isNotNull);
  });

  test(
    'Profession refuses to delete a characteristic containing the active skill',
    () async {
      await professionController.createCustomProfession('Designer');
      final characteristic = await professionController.addCharacteristic(
        'Visual Design',
      );
      final skill = await professionController.addSkill(
        characteristicId: characteristic.id,
        name: 'Typography',
      );
      sessionGuard.activeSkillId = skill.id;

      await expectLater(
        professionController.deleteCharacteristic(characteristic.id),
        throwsA(isA<StateError>()),
      );

      expect(characteristicRepository.getById(characteristic.id), isNotNull);
      expect(skillRepository.getById(skill.id), isNotNull);
    },
  );

  test(
    'Profession skill deletion restores descendants after a partial failure',
    () async {
      await professionController.createCustomProfession('Designer');
      final characteristic = await professionController.addCharacteristic(
        'Visual Design',
      );
      final root = await professionController.addSkill(
        characteristicId: characteristic.id,
        name: 'Typography',
      );
      // Directly seed a legacy child to exercise deletion of a whole branch.
      final child = SkillModel.fromKind(
        id: 'profession-child',
        kind: SkillKindEnum.profession,
        name: 'Type Systems',
        order: 0,
        remainderSeconds: 0,
        customActivities: const [],
        createdAt: 2,
        characteristicId: characteristic.id,
        parentSkillId: root.id,
      );
      await skillRepository.save(child);
      skillRepository.failOnceAfterDelete = true;

      await expectLater(
        professionController.deleteSkill(root.id),
        throwsA(isA<StateError>()),
      );

      expect(skillRepository.getById(root.id), isNotNull);
      expect(skillRepository.getById(child.id), isNotNull);
    },
  );
}

Future<void> _saveSkillXp(
  PointsRepository repository,
  String skillId,
  int skillXp,
  String idempotencyKey,
) => repository.save(
  idempotencyKey,
  PointsEntryModel.fromSource(
    dayKey: '2026-12-12',
    at: 1,
    source: PointsSourceEnum.skillSession,
    skillId: skillId,
    skillKindKey: SkillKindEnum.profession.name,
    skillXp: skillXp,
    characterXp: skillXp,
    weight: 1,
  ),
);

void _registerAdapter<T>(int typeId, TypeAdapter<T> adapter) {
  if (!Hive.isAdapterRegistered(typeId)) Hive.registerAdapter(adapter);
}

class _FakeSkillSessionDeletionGuard implements SkillSessionDeletionGuard {
  String? activeSkillId;

  @override
  Future<T> runWithNoActiveSessionFor<T>(
    Set<String> skillIds,
    Future<T> Function() operation,
  ) async {
    final active = activeSkillId;
    if (active != null && skillIds.contains(active)) {
      throw StateError(
        'Finish or discard the active skill session before deleting this skill.',
      );
    }
    return operation();
  }
}

class _FaultInjectingSkillRepository extends SkillRepository {
  _FaultInjectingSkillRepository(super.box);

  bool failOnceAfterDelete = false;
  bool failOnceAfterSave = false;

  @override
  Future<void> save(SkillModel skill) async {
    await super.save(skill);
    if (!failOnceAfterSave) return;
    failOnceAfterSave = false;
    throw StateError('Injected failure after skill record was saved.');
  }

  @override
  Future<void> deleteMany(Iterable<String> ids) async {
    await super.deleteMany(ids);
    if (!failOnceAfterDelete) return;
    failOnceAfterDelete = false;
    throw StateError('Injected failure after skill records were deleted.');
  }
}

class _FaultInjectingCharacteristicRepository extends CharacteristicRepository {
  _FaultInjectingCharacteristicRepository(super.box);

  bool failOnceAfterDelete = false;
  bool failOnceAfterSave = false;

  @override
  Future<void> save(CharacteristicModel characteristic) async {
    await super.save(characteristic);
    if (!failOnceAfterSave) return;
    failOnceAfterSave = false;
    throw StateError('Injected failure after characteristic record was saved.');
  }

  @override
  Future<void> delete(String id) async {
    await super.delete(id);
    if (!failOnceAfterDelete) return;
    failOnceAfterDelete = false;
    throw StateError(
      'Injected failure after characteristic record was deleted.',
    );
  }
}
