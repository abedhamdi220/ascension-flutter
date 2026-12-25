import 'dart:convert';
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
import 'package:life_game/core/domain/attention_rules.dart';
import 'package:life_game/core/enums/attention_event_enum.dart';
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
  late PreferencesManager preferences;
  late FocusController controller;
  late GuardedClock clock;
  late ManualClock manualClock;
  late AttentionService attentionService;
  late AttentionRepository attentionRepository;
  late ProgressRepository progressRepository;
  late SpendItemRepository spendRepository;
  late IdGenerator idGenerator;
  late List<MethodCall> notificationCalls;
  late Set<String> failingNotificationMethods;

  const notificationChannel = MethodChannel(
    'com.example.game/chess_durability_test',
  );

  setUp(() async {
    notificationCalls = <MethodCall>[];
    failingNotificationMethods = <String>{};
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(notificationChannel, (call) async {
          notificationCalls.add(call);
          return !failingNotificationMethods.contains(call.method);
        });

    tempDirectory = await Directory.systemTemp.createTemp(
      'life-game-chess-durability-',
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
    attentionRepository = AttentionRepository(attentionBox);
    manualClock = ManualClock(DateTime.utc(2026, 12, 23, 12));
    clock = GuardedClock(manualClock);
    idGenerator = IdGenerator(clock: clock, random: Random(11));
    SharedPreferences.setMockInitialValues(<String, Object>{});
    preferences = PreferencesManager(await SharedPreferences.getInstance());
    attentionService = AttentionService(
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
      sessionNotifications: const SessionNotificationService(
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

  test('blocks a second startChessSession while one is active', () async {
    final first = await controller.startChessSession(
      mode: 'play',
      url: EconomyConfig.chessPlayUrl,
    );
    expect(controller.activeChessSession?.id, first.id);

    await expectLater(
      () => controller.startChessSession(
        mode: 'study',
        url: EconomyConfig.lichessStudyUrl,
      ),
      throwsA(isA<StateError>()),
    );
    expect(controller.activeChessSession?.id, first.id);
    expect(controller.activeChessSession?.mode, 'play');
  });

  test('rejects a second Chess start while the first start is awaiting persistence', () async {
    final firstStart = controller.startChessSession(
      mode: 'play',
      url: EconomyConfig.chessPlayUrl,
    );

    await expectLater(
      () => controller.startChessSession(
        mode: 'study',
        url: EconomyConfig.lichessStudyUrl,
      ),
      throwsA(isA<StateError>()),
    );

    final first = await firstStart;
    expect(controller.activeChessSession?.id, first.id);
    expect(controller.activeChessSession?.mode, 'play');
  });

  test('fails closed when persisted Chess session JSON is corrupted', () async {
    final shared = await SharedPreferences.getInstance();
    await shared.setString('active_chess_session', '{not-json');

    await expectLater(
      () => controller.startChessSession(
        mode: 'play',
        url: EconomyConfig.chessPlayUrl,
      ),
      throwsA(isA<StateError>()),
    );
    expect(controller.activeChessSession, isNull);
    expect(preferences.activeChessSession, '{not-json');
  });

  test(
    'rejects a persisted Chess session whose URL does not match its mode',
    () async {
      final shared = await SharedPreferences.getInstance();
      await shared.setString(
        'active_chess_session',
        jsonEncode({
          'id': 'bad-link-session',
          'mode': 'play',
          'url': EconomyConfig.lichessStudyUrl,
          'startedAt': manualClock.now().millisecondsSinceEpoch,
          'pausedAt': null,
          'pausedSeconds': 0,
        }),
      );

      await expectLater(
        () => controller.startChessSession(
          mode: 'play',
          url: EconomyConfig.chessPlayUrl,
        ),
        throwsA(isA<StateError>()),
      );
      expect(controller.activeChessSession, isNull);
    },
  );

  test(
    'rejects a completion receipt with inconsistent reward ledger fields',
    () async {
      final inconsistent = ChessCompletionReceipt(
        sessionId: 'receipt-1',
        displayLabel: 'Chess play',
        elapsedSeconds: 300,
        rewardsEarned: 2,
        attentionGain: EconomyConfig.chessAttentionGain,
        remainingSeconds: 0,
        attentionBefore: 50,
        rewardApplied: false,
      );

      expect(
        ChessCompletionReceipt.tryParse(jsonEncode(inconsistent.toJson())),
        isNull,
      );
    },
  );

  test('fails closed for a corrupted completion receipt', () async {
    final shared = await SharedPreferences.getInstance();
    await shared.setString('chess_completion_receipt', '{not-json');

    await expectLater(
      () => controller.startChessSession(
        mode: 'play',
        url: EconomyConfig.chessPlayUrl,
      ),
      throwsA(isA<StateError>()),
    );
    await expectLater(
      controller.recoverPendingChessCompletion(),
      throwsA(isA<StateError>()),
    );
    expect(
      await controller.discardChessSession(expectedSessionId: 'anything'),
      isFalse,
    );
    expect(preferences.chessCompletionReceipt, '{not-json');
  });

  test(
    'records failed Android notification synchronization for reconciliation',
    () async {
      failingNotificationMethods.add('scheduleSession');
      failingNotificationMethods.add('showLiveChronometer');

      final session = await controller.startChessSession(
        mode: 'play',
        url: EconomyConfig.chessPlayUrl,
      );

      expect(controller.activeChessSession?.id, session.id);
      expect(controller.notificationSyncPending, isTrue);
      expect(notificationCalls, isNotEmpty);
    },
  );

  test('keeps Chess receipt after native cancellation failure and retries idempotently', () async {
    final session = await controller.startChessSession(
      mode: 'play',
      url: EconomyConfig.chessPlayUrl,
    );
    manualClock.advance(const Duration(seconds: 600));
    failingNotificationMethods.add('cancelSession');
    failingNotificationMethods.add('cancelLiveChronometer');

    final firstFinish = await controller.finishChessSession(
      expectedSessionId: session.id,
    );
    final attentionAfterFirstFinish = controller.attention;
    final accumulatedAfterFirstFinish = preferences.chessAccumulatedSeconds;
    expect(firstFinish.rewardsEarned, 1);
    expect(preferences.chessCompletionReceipt, isNotNull);
    expect(controller.notificationSyncPending, isTrue);
    expect(controller.activeChessSession, isNull);

    final failedRetry = await controller.recoverPendingChessCompletion();
    expect(failedRetry, isNotNull);
    expect(failedRetry!.earnedReward, isTrue);
    expect(controller.attention, closeTo(attentionAfterFirstFinish, 0.000001));
    expect(preferences.chessAccumulatedSeconds, accumulatedAfterFirstFinish);
    expect(preferences.chessCompletionReceipt, isNotNull);

    failingNotificationMethods.clear();
    final successfulRetry = await controller.recoverPendingChessCompletion();
    expect(successfulRetry, isNotNull);
    expect(successfulRetry!.earnedReward, isTrue);
    expect(controller.attention, closeTo(attentionAfterFirstFinish, 0.000001));
    expect(preferences.chessAccumulatedSeconds, accumulatedAfterFirstFinish);
    expect(preferences.chessCompletionReceipt, isNull);
  });

  test('discardChessSession ignores wrong expectedSessionId', () async {
    final first = await controller.startChessSession(
      mode: 'play',
      url: EconomyConfig.chessPlayUrl,
    );

    final discardedWrong = await controller.discardChessSession(
      expectedSessionId: 'stale-other-session',
    );
    expect(discardedWrong, isFalse);
    expect(controller.activeChessSession?.id, first.id);

    final discardedRight = await controller.discardChessSession(
      expectedSessionId: first.id,
    );
    expect(discardedRight, isTrue);
    expect(controller.activeChessSession, isNull);
  });

  test('recovers interrupted Chess finish from frozen receipt without double-counting', () async {
    await preferences.setChessAccumulatedSeconds(500);
    final session = await controller.startChessSession(
      mode: 'play',
      url: EconomyConfig.chessPlayUrl,
    );
    manualClock.advance(const Duration(seconds: 300));

    // Simulate a process kill RIGHT AFTER reward was applied AND remaining
    // seconds (200) were saved, BEFORE activeChessSession was cleared.
    await preferences.setChessAccumulatedSeconds(200);
    final frozenReceipt = ChessCompletionReceipt(
      sessionId: session.id,
      displayLabel: session.displayLabel,
      elapsedSeconds: 300,
      rewardsEarned: 1,
      attentionGain: EconomyConfig.chessAttentionGain,
      remainingSeconds: 200,
      attentionBefore: controller.attention,
      attentionAfter: controller.attention,
      rewardApplied: true,
      accumulatorSaved: true,
      sessionCleared: false,
    );
    await preferences.setChessCompletionReceipt(
      jsonEncode(frozenReceipt.toJson()),
    );

    final recovered = await controller.recoverPendingChessCompletion();
    expect(recovered, isNotNull);
    expect(recovered!.addedSeconds, 300);
    expect(recovered.accumulatedSeconds, 200);
    expect(recovered.earnedReward, isTrue);
    expect(preferences.chessAccumulatedSeconds, 200);
    expect(controller.activeChessSession, isNull);
    expect(preferences.chessCompletionReceipt, isNull);
  });

  test(
    'recovery applies a reward when the crash happened after receipt creation',
    () async {
      final session = await controller.startChessSession(
        mode: 'play',
        url: EconomyConfig.chessPlayUrl,
      );
      manualClock.advance(const Duration(seconds: 600));
      final before = controller.attention;
      final pendingReceipt = ChessCompletionReceipt(
        sessionId: session.id,
        displayLabel: session.displayLabel,
        elapsedSeconds: 600,
        rewardsEarned: 1,
        attentionGain: EconomyConfig.chessAttentionGain,
        remainingSeconds: 0,
        attentionBefore: before,
      );
      await preferences.setChessCompletionReceipt(
        jsonEncode(pendingReceipt.toJson()),
      );

      final recovered = await controller.recoverPendingChessCompletion();

      expect(recovered, isNotNull);
      expect(recovered!.rewardsEarned, 1);
      expect(
        controller.attention,
        closeTo(
          AttentionRules.clamp(before + EconomyConfig.chessAttentionGain),
          0.000001,
        ),
      );
      expect(
        attentionRepository
            .getAll()
            .where(
              (record) => record.operationKey == 'recover:chess:${session.id}',
            )
            .length,
        1,
      );
      expect(preferences.chessAccumulatedSeconds, 0);
      expect(preferences.activeChessSession, isNull);
      expect(preferences.chessCompletionReceipt, isNull);
    },
  );

  test(
    'recovery is idempotent if reward commit succeeded before receipt update',
    () async {
      final session = await controller.startChessSession(
        mode: 'study',
        url: EconomyConfig.lichessStudyUrl,
      );
      manualClock.advance(const Duration(seconds: 600));
      final before = controller.attention;
      final pendingReceipt = ChessCompletionReceipt(
        sessionId: session.id,
        displayLabel: session.displayLabel,
        elapsedSeconds: 600,
        rewardsEarned: 1,
        attentionGain: EconomyConfig.chessAttentionGain,
        remainingSeconds: 0,
        attentionBefore: before,
      );
      await preferences.setChessCompletionReceipt(
        jsonEncode(pendingReceipt.toJson()),
      );

      // Simulate the durable ledger write completing immediately before a
      // process death, while the receipt still says rewardApplied=false.
      await attentionService.apply(
        event: AttentionEventEnum.recover,
        delta: EconomyConfig.chessAttentionGain,
        detail: session.displayLabel,
        operationKey: 'recover:chess:${session.id}',
        durationSeconds: 600,
        score: 100,
      );
      final afterFirstCommit = controller.attention;

      final recovered = await controller.recoverPendingChessCompletion();

      expect(recovered, isNotNull);
      expect(recovered!.earnedReward, isTrue);
      expect(controller.attention, closeTo(afterFirstCommit, 0.000001));
      expect(
        controller.attention,
        closeTo(
          AttentionRules.clamp(before + EconomyConfig.chessAttentionGain),
          0.000001,
        ),
      );
      expect(
        attentionRepository
            .getAll()
            .where(
              (record) => record.operationKey == 'recover:chess:${session.id}',
            )
            .length,
        1,
      );
      expect(preferences.chessCompletionReceipt, isNull);
    },
  );

  test('exact 599 / 600 / 601 second chess reward boundaries', () async {
    for (final (seconds, expectedRewards, expectedRemainder) in [
      (599, 0, 599),
      (600, 1, 0),
      (601, 1, 1),
    ]) {
      await preferences.setChessAccumulatedSeconds(0);
      final session = await controller.startChessSession(
        mode: 'study',
        url: EconomyConfig.lichessStudyUrl,
      );
      manualClock.advance(Duration(seconds: seconds));
      final outcome = await controller.finishChessSession(
        expectedSessionId: session.id,
      );
      expect(outcome.rewardsEarned, expectedRewards, reason: 'at $seconds s');
      expect(
        outcome.accumulatedSeconds,
        expectedRemainder,
        reason: 'at $seconds s',
      );
      expect(preferences.chessAccumulatedSeconds, expectedRemainder);
      expect(controller.activeChessSession, isNull);

      // Second finish on the same completed session must fail safely.
      await expectLater(
        () => controller.finishChessSession(expectedSessionId: session.id),
        throwsA(isA<StateError>()),
      );
    }
  });
}
