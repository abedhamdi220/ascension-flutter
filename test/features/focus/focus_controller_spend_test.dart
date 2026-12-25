import 'dart:io';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:life_game/core/clock.dart';
import 'package:life_game/core/constants/constants.dart';
import 'package:life_game/core/constants/economy_config.dart';
import 'package:life_game/core/data/local/preferences_manager.dart';
import 'package:life_game/core/data/repositories/attention_repository.dart';
import 'package:life_game/core/data/repositories/progress_repository.dart';
import 'package:life_game/core/data/repositories/spend_item_repository.dart';
import 'package:life_game/core/id_generator.dart';
import 'package:life_game/core/models/attention_record_model.dart';
import 'package:life_game/core/models/progress_model.dart';
import 'package:life_game/core/models/spend_item_model.dart';
import 'package:life_game/core/services/attention_service.dart';
import 'package:life_game/core/services/session_notification_service.dart';
import 'package:life_game/features/focus/presentation/controllers/focus_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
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
  late List<MethodCall> notificationCalls;

  const notificationChannel = MethodChannel(
    'com.example.game/focus_controller_notification_test',
  );

  setUp(() async {
    notificationCalls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(notificationChannel, (call) async {
          notificationCalls.add(call);
          return null;
        });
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
      preferences: preferences,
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
      sessionNotifications: SessionNotificationService(
        channel: notificationChannel,
      ),
    );
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(notificationChannel, null);
    controller.dispose();
    await Future<void>.delayed(Duration.zero);
    await Hive.close();
    await tempDirectory.delete(recursive: true);
  });

  test(
    'chess notification actions pause and resume only the owning session',
    () async {
      await controller.startChessSession(
        mode: 'play',
        url: EconomyConfig.chessPlayUrl,
      );
      final sessionId = controller.activeChessSession!.id;

      manualClock.advance(const Duration(minutes: 15));
      expect(
        await controller.pauseChessSessionIfRunning(
          expectedSessionId: 'stale-session',
        ),
        isFalse,
      );
      expect(
        await controller.pauseChessSessionIfRunning(
          expectedSessionId: sessionId,
        ),
        isTrue,
      );

      final paused = controller.activeChessSession!;
      expect(paused.id, sessionId);
      expect(paused.isPaused, isTrue);
      expect(paused.elapsedSeconds(clock.now()), 15 * 60);
      manualClock.advance(const Duration(hours: 1));
      expect(
        controller.activeChessSession!.elapsedSeconds(clock.now()),
        15 * 60,
      );

      expect(
        await controller.resumeChessSessionIfPaused(
          expectedSessionId: 'stale-session',
        ),
        isFalse,
      );
      expect(
        await controller.resumeChessSessionIfPaused(
          expectedSessionId: sessionId,
        ),
        isTrue,
      );
      final resumed = controller.activeChessSession!;
      expect(resumed.isPaused, isFalse);
      expect(resumed.elapsedSeconds(clock.now()), 15 * 60);
      expect(resumed.pausedSeconds, 60 * 60);
    },
  );

  test(
    'Spend notification pause/resume restores only the remaining timers',
    () async {
      const activity = SpendItemModel(
        id: 'spend-actions',
        presetKey: 'spend-actions',
        name: 'Video',
        lossPer10Min: 5,
        archived: false,
        order: 0,
      );
      await spendRepository.save(activity);
      await controller.startSpend(item: activity, targetSeconds: 600);
      final sessionId = controller.activeSpendSession!.id;

      notificationCalls.clear();
      manualClock.advance(const Duration(seconds: 200));
      expect(
        await controller.pauseSpendSessionIfRunning(
          reason: SpendPauseReason.manual,
          expectedSessionId: sessionId,
        ),
        isTrue,
      );
      expect(
        notificationCalls
            .where((call) => call.method == 'cancelSession')
            .map((call) => (call.arguments as Map)['kind'])
            .toSet(),
        containsAll({
          'spend_target',
          'spend_cap',
          'spend_target_heads_up',
          'spend_cap_heads_up',
        }),
      );
      expect(
        notificationCalls.any((call) => call.method == 'cancelLiveChronometer'),
        isTrue,
      );

      notificationCalls.clear();
      manualClock.advance(const Duration(seconds: 90));
      expect(
        await controller.resumeSpendSessionIfPaused(
          expectedSessionId: sessionId,
        ),
        isTrue,
      );
      final schedules = notificationCalls
          .where((call) => call.method == 'scheduleSession')
          .map((call) => call.arguments as Map)
          .toList();
      expect(
        schedules.singleWhere(
          (args) => args['kind'] == 'spend_target',
        )['delaySeconds'],
        400,
      );
      expect(
        schedules.singleWhere(
          (args) => args['kind'] == 'spend_cap',
        )['delaySeconds'],
        EconomyConfig.maxSpendSessionSeconds - 200,
      );
      expect(
        schedules.singleWhere(
          (args) => args['kind'] == 'spend_target_heads_up',
        )['delaySeconds'],
        400 - EconomyConfig.spendTargetHeadsUpSeconds,
      );
      expect(
        schedules.singleWhere(
          (args) => args['kind'] == 'spend_cap_heads_up',
        )['delaySeconds'],
        EconomyConfig.maxSpendSessionSeconds -
            200 -
            EconomyConfig.sessionCapHeadsUpSeconds,
      );
      final live =
          notificationCalls
                  .singleWhere((call) => call.method == 'showLiveChronometer')
                  .arguments
              as Map;
      expect(live['sessionId'], sessionId);
      expect(live['countDown'], isTrue);
    },
  );

  test(
    'Spend target completion requests one immediate Android alert',
    () async {
      const activity = SpendItemModel(
        id: 'spend-target-alert',
        presetKey: 'spend-target-alert',
        name: 'Reading',
        lossPer10Min: 5,
        archived: false,
        order: 0,
      );
      await spendRepository.save(activity);
      await controller.startSpend(item: activity, targetSeconds: 5);
      final sessionId = controller.activeSpendSession!.id;

      notificationCalls.clear();
      manualClock.advance(const Duration(seconds: 5));
      expect(
        await controller.pauseSpendSessionIfRunning(
          reason: SpendPauseReason.targetReached,
          expectedSessionId: sessionId,
        ),
        isTrue,
      );

      final completionCall = notificationCalls.singleWhere(
        (call) => call.method == 'notifySpendTargetReached',
      );
      expect(completionCall.arguments, {
        'sessionId': sessionId,
        'itemName': 'Reading',
      });
      expect(
        notificationCalls
            .where((call) => call.method == 'cancelSession')
            .any((call) => (call.arguments as Map)['kind'] == 'spend_target'),
        isFalse,
      );
      expect(
        notificationCalls
            .where((call) => call.method == 'cancelSession')
            .map((call) => (call.arguments as Map)['kind']),
        containsAll({'spend_cap', 'spend_cap_heads_up'}),
      );
      expect(
        notificationCalls.any((call) => call.method == 'cancelLiveChronometer'),
        isTrue,
      );
      expect(
        controller.activeSpendSession!.pauseReason,
        SpendPauseReason.targetReached,
      );
    },
  );

  test(
    'Spend target equal to the hard cap delivers the cap completion alert',
    () async {
      const activity = SpendItemModel(
        id: 'spend-hard-cap-alert',
        presetKey: 'spend-hard-cap-alert',
        name: 'Long session',
        lossPer10Min: 5,
        archived: false,
        order: 0,
      );
      await spendRepository.save(activity);
      await controller.startSpend(
        item: activity,
        targetSeconds: EconomyConfig.maxSpendSessionSeconds,
      );
      final sessionId = controller.activeSpendSession!.id;

      notificationCalls.clear();
      manualClock.advance(
        Duration(seconds: EconomyConfig.maxSpendSessionSeconds),
      );
      expect(
        await controller.pauseSpendSessionIfRunning(
          reason: SpendPauseReason.targetReached,
          expectedSessionId: sessionId,
        ),
        isTrue,
      );

      expect(
        notificationCalls.any(
          (call) => call.method == 'notifySpendTargetReached',
        ),
        isFalse,
      );
      final capSchedule = notificationCalls.singleWhere(
        (call) =>
            call.method == 'scheduleSession' &&
            (call.arguments as Map)['kind'] == 'spend_cap',
      );
      expect((capSchedule.arguments as Map)['delaySeconds'], 0);
      expect(
        notificationCalls
            .where((call) => call.method == 'cancelSession')
            .any((call) => (call.arguments as Map)['kind'] == 'spend_cap'),
        isFalse,
      );
      expect(
        notificationCalls
            .where((call) => call.method == 'cancelSession')
            .any((call) => (call.arguments as Map)['kind'] == 'spend_target'),
        isTrue,
      );
    },
  );

  test(
    'Chess pause/resume does not duplicate a delivered one-shot check-in',
    () async {
      await controller.startChessSession(
        mode: 'play',
        url: EconomyConfig.chessPlayUrl,
      );
      final sessionId = controller.activeChessSession!.id;

      // The 30-minute one-shot reminder becomes due before the user pauses.
      manualClock.advance(const Duration(minutes: 35));
      notificationCalls.clear();
      expect(
        await controller.pauseChessSessionIfRunning(
          expectedSessionId: sessionId,
        ),
        isTrue,
      );
      expect(
        notificationCalls
            .where((call) => call.method == 'cancelSession')
            .map((call) => (call.arguments as Map)['kind']),
        containsAll({'chess_check_in', 'chess_cap', 'chess_cap_heads_up'}),
      );

      notificationCalls.clear();
      manualClock.advance(const Duration(minutes: 5));
      expect(
        await controller.resumeChessSessionIfPaused(
          expectedSessionId: sessionId,
        ),
        isTrue,
      );
      expect(
        notificationCalls
            .where((call) => call.method == 'scheduleSession')
            .map((call) => (call.arguments as Map)['kind']),
        isNot(contains('chess_check_in')),
      );
      expect(
        notificationCalls
            .where((call) => call.method == 'scheduleSession')
            .map((call) => (call.arguments as Map)['kind']),
        containsAll({'chess_cap', 'chess_cap_heads_up'}),
      );
      expect(
        notificationCalls.any((call) => call.method == 'showLiveChronometer'),
        isTrue,
      );
    },
  );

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
    'does not pause a replacement session for a stale expected session ID',
    () async {
      const activity = SpendItemModel(
        id: 'expected-session-activity',
        presetKey: 'expected-session-activity',
        name: 'Expected Session Activity',
        lossPer10Min: 5,
        archived: false,
        order: 0,
      );
      await spendRepository.save(activity);
      await controller.startSpend(item: activity, targetSeconds: 600);
      final currentId = controller.activeSpendSession!.id;

      expect(
        await controller.pauseSpendSessionIfRunning(
          reason: SpendPauseReason.targetReached,
          expectedSessionId: 'stale-session-id',
        ),
        isFalse,
      );
      expect(controller.activeSpendSession!.id, currentId);
      expect(controller.activeSpendSession!.isPaused, isFalse);

      expect(
        await controller.pauseSpendSessionIfRunning(
          reason: SpendPauseReason.targetReached,
          expectedSessionId: currentId,
        ),
        isTrue,
      );
      expect(
        controller.activeSpendSession!.pauseReason,
        SpendPauseReason.targetReached,
      );
    },
  );

  test(
    'persists the target-reached resume decision with the active session',
    () async {
      const activity = SpendItemModel(
        id: 'target-reading',
        presetKey: 'target-reading',
        name: 'Target Reading',
        lossPer10Min: 5,
        archived: false,
        order: 0,
      );
      await spendRepository.save(activity);
      await controller.startSpend(item: activity, targetSeconds: 600);
      final sessionId = controller.activeSpendSession!.id;

      manualClock.advance(const Duration(seconds: 600));
      expect(
        await controller.pauseSpendSessionIfRunning(
          reason: SpendPauseReason.targetReached,
          expectedSessionId: sessionId,
        ),
        isTrue,
      );
      expect(
        await controller.resumeSpendSessionIfPaused(
          expectedSessionId: sessionId,
        ),
        isTrue,
      );

      final active = controller.activeSpendSession!;
      expect(active.targetReachedAcknowledged, isTrue);
      final restored = ActiveSpendSession.tryParse(
        preferences.activeSpendSession,
      );
      expect(restored, isNotNull);
      expect(restored!.targetReachedAcknowledged, isTrue);
    },
  );

  test(
    'does not resume a Spend session for a stale expected session ID',
    () async {
      const activity = SpendItemModel(
        id: 'resume-identity',
        presetKey: 'resume-identity',
        name: 'Resume Identity',
        lossPer10Min: 5,
        archived: false,
        order: 0,
      );
      await spendRepository.save(activity);
      await controller.startSpend(item: activity, targetSeconds: 600);
      final sessionId = controller.activeSpendSession!.id;
      expect(
        await controller.pauseSpendSessionIfRunning(
          reason: SpendPauseReason.eyeBreak,
          expectedSessionId: sessionId,
        ),
        isTrue,
      );

      expect(
        await controller.resumeSpendSessionIfPaused(
          expectedSessionId: 'stale-session-id',
        ),
        isFalse,
      );
      expect(controller.activeSpendSession!.id, sessionId);
      expect(controller.activeSpendSession!.isPaused, isTrue);
      expect(preferences.activeSpendSession, isNotNull);
    },
  );

  test(
    'a new Spend session starts with an unacknowledged target decision',
    () async {
      const activity = SpendItemModel(
        id: 'target-reset',
        presetKey: 'target-reset',
        name: 'Target Reset',
        lossPer10Min: 5,
        archived: false,
        order: 0,
      );
      await spendRepository.save(activity);

      await controller.startSpend(item: activity, targetSeconds: 5);
      final firstSessionId = controller.activeSpendSession!.id;
      manualClock.advance(const Duration(seconds: 5));
      expect(
        await controller.pauseSpendSessionIfRunning(
          reason: SpendPauseReason.targetReached,
          expectedSessionId: firstSessionId,
        ),
        isTrue,
      );
      expect(
        await controller.resumeSpendSessionIfPaused(
          expectedSessionId: firstSessionId,
        ),
        isTrue,
      );
      expect(controller.activeSpendSession!.targetReachedAcknowledged, isTrue);

      manualClock.advance(const Duration(seconds: 5));
      await controller.finishSpend();
      await controller.startSpend(item: activity, targetSeconds: 600);

      final nextSession = controller.activeSpendSession!;
      expect(nextSession.id, isNot(firstSessionId));
      expect(nextSession.targetReachedAcknowledged, isFalse);
      expect(nextSession.isPaused, isFalse);
    },
  );

  test('finishes with active time only after an Eye Break and records the critical transition once', () async {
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
      await controller.resumeSpendSessionIfPaused(expectedSessionId: sessionId),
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
  });
}

Future<SharedPreferences> _mockPreferences() async {
  SharedPreferences.setMockInitialValues({});
  return SharedPreferences.getInstance();
}
