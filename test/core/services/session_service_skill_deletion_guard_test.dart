import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:life_game/core/clock.dart';
import 'package:life_game/core/constants/constants.dart';
import 'package:life_game/core/data/local/preferences_manager.dart';
import 'package:life_game/core/data/repositories/attention_repository.dart';
import 'package:life_game/core/data/repositories/points_repository.dart';
import 'package:life_game/core/data/repositories/progress_repository.dart';
import 'package:life_game/core/data/repositories/session_repository.dart';
import 'package:life_game/core/data/repositories/skill_repository.dart';
import 'package:life_game/core/enums/skill_kind_enum.dart';
import 'package:life_game/core/id_generator.dart';
import 'package:life_game/core/models/attention_record_model.dart';
import 'package:life_game/core/models/points_entry_model.dart';
import 'package:life_game/core/models/progress_model.dart';
import 'package:life_game/core/models/session_model.dart';
import 'package:life_game/core/models/skill_model.dart';
import 'package:life_game/core/services/attention_service.dart';
import 'package:life_game/core/services/points_service.dart';
import 'package:life_game/core/services/session_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDirectory;
  late Box<SkillModel> skillBox;
  late Box<SessionModel> sessionBox;
  late Box<PointsEntryModel> pointsBox;
  late Box<ProgressModel> progressBox;
  late Box<AttentionRecordModel> attentionBox;
  late SkillRepository skillRepository;
  late SessionService sessionService;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    tempDirectory = await Directory.systemTemp.createTemp(
      'life-game-session-guard-',
    );
    Hive.init(tempDirectory.path);
    _registerAdapter<SkillModel>(HiveTypeIds.skill, SkillModelAdapter());
    _registerAdapter<SessionModel>(HiveTypeIds.session, SessionModelAdapter());
    _registerAdapter<PointsEntryModel>(
      HiveTypeIds.pointsEntry,
      PointsEntryModelAdapter(),
    );
    _registerAdapter<ProgressModel>(
      HiveTypeIds.progress,
      ProgressModelAdapter(),
    );
    _registerAdapter<AttentionRecordModel>(
      HiveTypeIds.attentionRecord,
      AttentionRecordModelAdapter(),
    );

    skillBox = await Hive.openBox<SkillModel>(BoxNames.skill);
    sessionBox = await Hive.openBox<SessionModel>(BoxNames.session);
    pointsBox = await Hive.openBox<PointsEntryModel>(BoxNames.ledger);
    progressBox = await Hive.openBox<ProgressModel>(BoxNames.progress);
    attentionBox = await Hive.openBox<AttentionRecordModel>(
      BoxNames.attentionLog,
    );

    final clock = GuardedClock(ManualClock(DateTime(2026, 12, 12, 10)));
    skillRepository = SkillRepository(skillBox);
    final pointsRepository = PointsRepository(pointsBox);
    final progressRepository = ProgressRepository(progressBox);
    final attentionRepository = AttentionRepository(attentionBox);
    final idGenerator = IdGenerator(clock: clock, random: Random(23));
    final pointsService = PointsService(
      progressRepository: progressRepository,
      pointsRepository: pointsRepository,
      clock: clock,
    );
    final preferences = PreferencesManager(
      await SharedPreferences.getInstance(),
    );
    final attentionService = AttentionService(
      progressRepository: progressRepository,
      attentionRepository: attentionRepository,
      preferences: preferences,
      clock: clock,
      idGenerator: idGenerator,
    );
    sessionService = SessionService(
      preferences: preferences,
      skillRepository: skillRepository,
      sessionRepository: SessionRepository(sessionBox),
      pointsRepository: pointsRepository,
      pointsService: pointsService,
      attentionService: attentionService,
      clock: clock,
      idGenerator: idGenerator,
    );
    await skillRepository.save(_skill('skill-in-use'));
  });

  tearDown(() async {
    await Hive.close();
    await tempDirectory.delete(recursive: true);
  });

  test(
    'guard rejects deletion when the same skill has an active session',
    () async {
      await sessionService.startSession(skillId: 'skill-in-use');

      await expectLater(
        sessionService.runWithNoActiveSessionFor({
          'skill-in-use',
        }, () async => 'deleted'),
        throwsA(isA<StateError>()),
      );
    },
  );

  test('guard allows a different skill while a session is active', () async {
    await sessionService.startSession(skillId: 'skill-in-use');

    final value = await sessionService.runWithNoActiveSessionFor({
      'another-skill',
    }, () async => 'safe');

    expect(value, 'safe');
  });

  test(
    'session start waits until a protected skill deletion has completed',
    () async {
      final entered = Completer<void>();
      final releaseDeletion = Completer<void>();

      final deletion = sessionService.runWithNoActiveSessionFor(
        {'skill-in-use'},
        () async {
          entered.complete();
          await skillRepository.delete('skill-in-use');
          await releaseDeletion.future;
        },
      );
      await entered.future;

      final pendingStart = sessionService.startSession(skillId: 'skill-in-use');
      final pendingStartFailure = expectLater(
        pendingStart,
        throwsA(isA<StateError>()),
      );
      releaseDeletion.complete();
      await deletion;
      await pendingStartFailure;
      expect(sessionService.activeSession, isNull);
    },
  );
}

void _registerAdapter<T>(int typeId, TypeAdapter<T> adapter) {
  if (!Hive.isAdapterRegistered(typeId)) Hive.registerAdapter(adapter);
}

SkillModel _skill(String id) => SkillModel.fromKind(
  id: id,
  kind: SkillKindEnum.profession,
  name: 'Test skill',
  order: 0,
  remainderSeconds: 0,
  customActivities: const [],
  createdAt: 1,
  characteristicId: 'characteristic-1',
);
