import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:life_game/core/clock.dart';
import 'package:life_game/core/constants/constants.dart';
import 'package:life_game/core/data/repositories/points_repository.dart';
import 'package:life_game/core/data/repositories/progress_repository.dart';
import 'package:life_game/core/data/repositories/skill_repository.dart';
import 'package:life_game/core/enums/skill_kind_enum.dart';
import 'package:life_game/core/id_generator.dart';
import 'package:life_game/core/models/points_entry_model.dart';
import 'package:life_game/core/models/progress_model.dart';
import 'package:life_game/core/models/skill_model.dart';
import 'package:life_game/core/services/points_service.dart';
import 'package:life_game/core/services/skill_session_deletion_guard.dart';
import 'package:life_game/features/foundation/presentation/controllers/foundation_controller.dart';

class _NoActiveSkillSessionGuard implements SkillSessionDeletionGuard {
  @override
  Future<T> runWithNoActiveSessionFor<T>(
    Set<String> skillIds,
    Future<T> Function() operation,
  ) => operation();
}

void main() {
  late Directory tempDirectory;
  late Box<SkillModel> skillBox;
  late Box<PointsEntryModel> pointsBox;
  late Box<ProgressModel> progressBox;
  late SkillRepository skillRepository;
  late PointsRepository pointsRepository;
  late ProgressRepository progressRepository;
  late FoundationController controller;

  setUp(() async {
    tempDirectory = await Directory.systemTemp.createTemp(
      'life-game-foundation-point-idempotency-',
    );
    Hive.init(tempDirectory.path);

    if (!Hive.isAdapterRegistered(HiveTypeIds.skill)) {
      Hive.registerAdapter(SkillModelAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveTypeIds.pointsEntry)) {
      Hive.registerAdapter(PointsEntryModelAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveTypeIds.progress)) {
      Hive.registerAdapter(ProgressModelAdapter());
    }

    skillBox = await Hive.openBox<SkillModel>(BoxNames.skill);
    pointsBox = await Hive.openBox<PointsEntryModel>(BoxNames.ledger);
    progressBox = await Hive.openBox<ProgressModel>(BoxNames.progress);
    skillRepository = SkillRepository(skillBox);
    pointsRepository = PointsRepository(pointsBox);
    progressRepository = ProgressRepository(progressBox);

    final clock = GuardedClock(ManualClock(DateTime(2026, 12, 23, 12)));
    final ids = IdGenerator(clock: clock, random: Random(73));
    final pointsService = PointsService(
      progressRepository: progressRepository,
      pointsRepository: pointsRepository,
      clock: clock,
    );
    controller = FoundationController(
      skillRepository: skillRepository,
      pointsRepository: pointsRepository,
      pointsService: pointsService,
      sessionGuard: _NoActiveSkillSessionGuard(),
      idGenerator: ids,
      clock: clock,
    );
    await skillRepository.save(
      SkillModel.fromKind(
        id: 'foundation-root-test',
        kind: SkillKindEnum.foundation,
        name: 'Foundation root',
        order: 0,
        remainderSeconds: 0,
        customActivities: const [],
        createdAt: clock.now().millisecondsSinceEpoch,
      ),
    );
  });

  tearDown(() async {
    controller.dispose();
    await Future<void>.delayed(Duration.zero);
    await Hive.close();
    await tempDirectory.delete(recursive: true);
  });

  test(
    'two simultaneous taps for one skill share exactly one XP award',
    () async {
      final results = await Future.wait([
        controller.addSkillPoint('foundation-root-test'),
        controller.addSkillPoint('foundation-root-test'),
      ]);

      expect(results, hasLength(2));
      expect(results[0].afterXp, 1);
      expect(results[1].afterXp, 1);
      expect(pointsRepository.sumSkillXpForSkill('foundation-root-test'), 1);
      expect(pointsRepository.totalCharacterXp, 1);
      expect(pointsBox.length, 1);
    },
  );

  test(
    'a later intentional tap after completion still awards another point',
    () async {
      await controller.addSkillPoint('foundation-root-test');
      await controller.addSkillPoint('foundation-root-test');

      expect(pointsRepository.sumSkillXpForSkill('foundation-root-test'), 2);
      expect(pointsRepository.totalCharacterXp, 2);
      expect(pointsBox.length, 2);
    },
  );

  test('concurrent taps for different skills remain independent', () async {
    await skillRepository.save(
      SkillModel.fromKind(
        id: 'foundation-second-test',
        kind: SkillKindEnum.foundation,
        name: 'Second root',
        order: 1,
        remainderSeconds: 0,
        customActivities: const [],
        createdAt: DateTime(2026, 12, 23, 12).millisecondsSinceEpoch,
      ),
    );

    await Future.wait([
      controller.addSkillPoint('foundation-root-test'),
      controller.addSkillPoint('foundation-second-test'),
    ]);

    expect(pointsRepository.sumSkillXpForSkill('foundation-root-test'), 1);
    expect(pointsRepository.sumSkillXpForSkill('foundation-second-test'), 1);
    expect(pointsRepository.totalCharacterXp, 2);
  });
}
