import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:life_game/core/clock.dart';
import 'package:life_game/core/constants/constants.dart';
import 'package:life_game/core/data/local/preferences_manager.dart';
import 'package:life_game/core/data/repositories/attention_repository.dart';
import 'package:life_game/core/data/repositories/progress_repository.dart';
import 'package:life_game/core/data/repositories/spend_item_repository.dart';
import 'package:life_game/core/id_generator.dart';
import 'package:life_game/core/models/attention_record_model.dart';
import 'package:life_game/core/models/progress_model.dart';
import 'package:life_game/core/models/spend_item_model.dart';
import 'package:life_game/core/services/attention_service.dart';
import 'package:life_game/features/focus/presentation/controllers/focus_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Directory tempDirectory;
  late Box<SpendItemModel> spendBox;
  late Box<ProgressModel> progressBox;
  late Box<AttentionRecordModel> attentionBox;
  late SpendItemRepository spendRepository;
  late PreferencesManager preferences;
  late FocusController controller;
  late GuardedClock clock;
  late ManualClock manualClock;
  late ProgressRepository progressRepository;

  setUp(() async {
    tempDirectory = await Directory.systemTemp.createTemp(
      'life-game-focus-spend-',
    );
    Hive.init(tempDirectory.path);
    if (!Hive.isAdapterRegistered(HiveTypeIds.spendItem)) {
      Hive.registerAdapter(SpendItemModelAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveTypeIds.progress)) {
      Hive.registerAdapter(ProgressModelAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveTypeIds.attentionRecord)) {
      Hive.registerAdapter(AttentionRecordModelAdapter());
    }

    spendBox = await Hive.openBox<SpendItemModel>(BoxNames.spendItem);
    progressBox = await Hive.openBox<ProgressModel>(BoxNames.progress);
    attentionBox = await Hive.openBox<AttentionRecordModel>(
      BoxNames.attentionLog,
    );
    spendRepository = SpendItemRepository(spendBox);
    progressRepository = ProgressRepository(progressBox);
    final attentionRepository = AttentionRepository(attentionBox);
    manualClock = ManualClock(DateTime.utc(2026, 12, 12, 10));
    clock = GuardedClock(manualClock);
    final idGenerator = IdGenerator(clock: clock, random: Random(7));
    preferences = PreferencesManager(await _mockPreferences());
    final attentionService = AttentionService(
      progressRepository: progressRepository,
      attentionRepository: attentionRepository,
      clock: clock,
      idGenerator: idGenerator,
    );

    controller = FocusController(
      attentionService: attentionService,
      attentionRepository: attentionRepository,
      progressRepository: progressRepository,
      spendItemRepository: spendRepository,
      preferences: preferences,
      clock: clock,
      idGenerator: idGenerator,
    );
  });

  tearDown(() async {
    controller.dispose();
    await Future<void>.delayed(Duration.zero);
    await Hive.close();
    await tempDirectory.delete(recursive: true);
  });

  test(
    'does not start a session from a stale selection after archiving',
    () async {
      const selected = SpendItemModel(
        id: 'learning',
        presetKey: 'learning',
        name: 'Learning',
        lossPer10Min: 7,
        archived: false,
        order: 0,
      );
      await spendRepository.save(selected);

      // The sheet still holds [selected], while Settings archives the record.
      await spendRepository.save(selected.copyWith(archived: true));

      await expectLater(
        controller.startSpend(item: selected, targetSeconds: 600),
        throwsA(isA<StateError>()),
      );

      expect(controller.activeSpendSession, isNull);
      expect(preferences.activeSpendSession, isNull);
    },
  );

  test('uses the latest persisted activity snapshot when starting', () async {
    const staleSelection = SpendItemModel(
      id: 'learning',
      presetKey: 'learning',
      name: 'Old name',
      lossPer10Min: 5,
      archived: false,
      order: 0,
    );
    const currentRecord = SpendItemModel(
      id: 'learning',
      presetKey: 'learning',
      name: 'Updated name',
      lossPer10Min: 12,
      archived: false,
      order: 0,
    );
    await spendRepository.save(currentRecord);

    await controller.startSpend(item: staleSelection, targetSeconds: 600);

    expect(controller.activeSpendSession?.itemName, 'Updated name');
    expect(controller.activeSpendSession?.lossPer10Min, 12);
    expect(controller.activeSpendSession?.itemId, 'learning');
  });

  test(
    'finishes with active time only after an Eye Break and records the critical transition once',
    () async {
      const activity = SpendItemModel(
        id: 'deep-reading',
        presetKey: 'deep-reading',
        name: 'Deep Reading',
        lossPer10Min: 5,
        archived: false,
        order: 0,
      );
      await spendRepository.save(activity);
      await progressRepository.save(
        ProgressModel(
          totalCharacterXp: 0,
          attention: 24,
          lastKnownAt: clock.now().toUtc().millisecondsSinceEpoch,
        ),
      );

      await controller.startSpend(item: activity, targetSeconds: 1800);
      final sessionId = controller.activeSpendSession!.id;

      manualClock.advance(const Duration(minutes: 10));
      expect(await controller.pauseSpendSessionIfRunning(), isTrue);
      expect(controller.activeSpendSession!.isPaused, isTrue);

      // Eye Rest time must not contribute to the eventual Spend loss.
      manualClock.advance(const Duration(seconds: 30));
      expect(
        await controller.resumeSpendSessionIfPaused(
          expectedSessionId: sessionId,
        ),
        isTrue,
      );
      manualClock.advance(const Duration(minutes: 2));

      final result = await controller.finishSpend();

      // 12 active minutes × 5 points per 10 minutes = 6 points lost.
      expect(result.before, 24);
      expect(result.after, 18);
      expect(result.appliedDelta, -6);
      expect(result.record.durationSeconds, 12 * 60);
      expect(result.enteredCritical, isTrue);
      expect(controller.activeSpendSession, isNull);
      expect(preferences.activeSpendSession, isNull);
      expect(controller.history, hasLength(1));
      expect(controller.history.single.operationKey, 'spend:$sessionId');
    },
  );
}

Future<SharedPreferences> _mockPreferences() async {
  SharedPreferences.setMockInitialValues({});
  return SharedPreferences.getInstance();
}
