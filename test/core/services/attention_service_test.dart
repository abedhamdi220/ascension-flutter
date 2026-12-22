import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:life_game/core/clock.dart';
import 'package:life_game/core/constants/constants.dart';
import 'package:life_game/core/data/local/preferences_manager.dart';
import 'package:life_game/core/data/repositories/attention_repository.dart';
import 'package:life_game/core/data/repositories/progress_repository.dart';
import 'package:life_game/core/enums/attention_event_enum.dart';
import 'package:life_game/core/id_generator.dart';
import 'package:life_game/core/models/attention_record_model.dart';
import 'package:life_game/core/models/progress_model.dart';
import 'package:life_game/core/services/attention_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory tempDirectory;
  late Box<ProgressModel> progressBox;
  late Box<AttentionRecordModel> attentionBox;
  late ProgressRepository progressRepository;
  late AttentionRepository attentionRepository;
  late AttentionService service;
  late GuardedClock clock;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    tempDirectory = await Directory.systemTemp.createTemp(
      'life-game-attention-',
    );
    Hive.init(tempDirectory.path);
    if (!Hive.isAdapterRegistered(HiveTypeIds.progress)) {
      Hive.registerAdapter(ProgressModelAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveTypeIds.attentionRecord)) {
      Hive.registerAdapter(AttentionRecordModelAdapter());
    }
    progressBox = await Hive.openBox<ProgressModel>(BoxNames.progress);
    attentionBox = await Hive.openBox<AttentionRecordModel>(
      BoxNames.attentionLog,
    );
    progressRepository = ProgressRepository(progressBox);
    attentionRepository = AttentionRepository(attentionBox);
    clock = GuardedClock(ManualClock(DateTime(2026, 12, 12, 12)));
    service = AttentionService(
      progressRepository: progressRepository,
      attentionRepository: attentionRepository,
      preferences: PreferencesManager(await SharedPreferences.getInstance()),
      clock: clock,
      idGenerator: IdGenerator(clock: clock, random: Random(7)),
    );
    await progressRepository.save(
      ProgressModel(
        totalCharacterXp: 500,
        attention: 100,
        lastKnownAt: clock.now().toUtc().millisecondsSinceEpoch,
      ),
    );
  });

  tearDown(() async {
    await Hive.close();
    await tempDirectory.delete(recursive: true);
  });

  test(
    'Spend is persisted and retrying the same operation is idempotent',
    () async {
      final first = await service.apply(
        event: AttentionEventEnum.spend,
        delta: -15,
        detail: 'Deep Reading',
        operationKey: 'spend:session-1',
        durationSeconds: 1800,
      );
      final retry = await service.apply(
        event: AttentionEventEnum.spend,
        delta: -15,
        detail: 'Deep Reading',
        operationKey: 'spend:session-1',
        durationSeconds: 1800,
      );

      expect(first.after, 85);
      expect(retry.isDuplicate, isTrue);
      expect(progressRepository.getCurrent()?.attention, 85);
      expect(attentionRepository.getAll(), hasLength(1));
      expect(progressRepository.getCurrent()?.totalCharacterXp, 500);
    },
  );

  test(
    'restoring the event log repairs attention without changing XP',
    () async {
      await service.apply(
        event: AttentionEventEnum.spend,
        delta: -20,
        detail: 'Learning',
        operationKey: 'spend:restore-test',
        durationSeconds: 2400,
      );

      // Simulate process interruption after the event was committed, followed
      // by a stale progress snapshot being loaded from disk.
      await progressRepository.save(
        ProgressModel(
          totalCharacterXp: 1450,
          attention: 100,
          lastKnownAt: clock.now().toUtc().millisecondsSinceEpoch,
        ),
      );

      await service.restoreFromLog();

      expect(progressRepository.getCurrent()?.attention, 80);
      expect(progressRepository.getCurrent()?.totalCharacterXp, 1450);
    },
  );

  test(
    'Recover games are unlimited per local day and all rewards are recorded',
    () async {
      for (var index = 0; index < 6; index++) {
        await service.apply(
          event: AttentionEventEnum.recover,
          delta: 1,
          detail: index.isEven ? 'Schulte table' : 'Stroop effect',
          operationKey: 'recover:$index',
          score: 10,
        );
      }

      expect(service.recoverGamesToday, 6);
      expect(service.recoverGamesRemaining, greaterThan(0));

      final seventh = await service.apply(
        event: AttentionEventEnum.recover,
        delta: 1,
        detail: 'Schulte table',
        operationKey: 'recover:6',
        score: 10,
      );

      expect(seventh.isDuplicate, isFalse);
      expect(service.recoverGamesToday, 7);
      expect(attentionRepository.getAll(), hasLength(7));

      final retry = await service.apply(
        event: AttentionEventEnum.recover,
        delta: 1,
        detail: 'Schulte table',
        operationKey: 'recover:6',
        score: 10,
      );
      expect(retry.isDuplicate, isTrue);
      expect(service.recoverGamesToday, 7);
      expect(attentionRepository.getAll(), hasLength(7));
    },
  );

  test(
    'skill progress restores focus without consuming a Recover game',
    () async {
      await progressRepository.save(
        ProgressModel(
          totalCharacterXp: 500,
          attention: 70,
          lastKnownAt: clock.now().toUtc().millisecondsSinceEpoch,
        ),
      );
      final first = await service.apply(
        event: AttentionEventEnum.skillProgress,
        delta: 5,
        detail: 'Skill improvement',
        operationKey: 'skill-progress:session-1',
        durationSeconds: 600,
      );
      final retry = await service.apply(
        event: AttentionEventEnum.skillProgress,
        delta: 5,
        detail: 'Skill improvement',
        operationKey: 'skill-progress:session-1',
        durationSeconds: 600,
      );

      expect(first.after, 75);
      expect(first.appliedDelta, 5);
      expect(retry.isDuplicate, isTrue);
      expect(service.recoverGamesToday, 0);
      expect(attentionRepository.getAll(), hasLength(1));
    },
  );
}
