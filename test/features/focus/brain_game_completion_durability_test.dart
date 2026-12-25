import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:life_game/core/clock.dart';
import 'package:life_game/core/constants/constants.dart';
import 'package:life_game/core/constants/economy_config.dart';
import 'package:life_game/core/data/local/preferences_manager.dart';
import 'package:life_game/core/data/repositories/attention_repository.dart';
import 'package:life_game/core/data/repositories/progress_repository.dart';
import 'package:life_game/core/data/repositories/spend_item_repository.dart';
import 'package:life_game/core/enums/attention_event_enum.dart';
import 'package:life_game/core/id_generator.dart';
import 'package:life_game/core/models/attention_record_model.dart';
import 'package:life_game/core/models/progress_model.dart';
import 'package:life_game/core/models/spend_item_model.dart';
import 'package:life_game/core/services/attention_service.dart';
import 'package:life_game/core/services/session_notification_service.dart';
import 'package:life_game/features/focus/presentation/controllers/focus_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _BlockingFocusNotifications extends SessionNotificationService {
  final Completer<bool> chessCheckIn = Completer<bool>();

  @override
  Future<bool> scheduleChessCheckIn({
    required String sessionId,
    required int delaySeconds,
  }) => chessCheckIn.future;

  @override
  Future<bool> scheduleChessCap({
    required String sessionId,
    required int delaySeconds,
  }) async => true;

  @override
  Future<bool> showChessLiveTimer({
    required String sessionId,
    required int startedAtWallMs,
  }) async => true;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDirectory;
  late Box<SpendItemModel> spendBox;
  late Box<ProgressModel> progressBox;
  late Box<AttentionRecordModel> attentionBox;
  late PreferencesManager preferences;
  late ManualClock manualClock;
  late GuardedClock clock;
  late IdGenerator idGenerator;
  late AttentionRepository attentionRepository;
  late ProgressRepository progressRepository;
  late AttentionService attentionService;
  late FocusController controller;

  setUp(() async {
    tempDirectory = await Directory.systemTemp.createTemp(
      'life-game-brain-game-completion-',
    );
    Hive.init(tempDirectory.path);
    SharedPreferences.setMockInitialValues(<String, Object>{});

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
    attentionRepository = AttentionRepository(attentionBox);
    progressRepository = ProgressRepository(progressBox);
    manualClock = ManualClock(DateTime(2026, 12, 23, 12));
    clock = GuardedClock(manualClock);
    idGenerator = IdGenerator(clock: clock, random: Random(41));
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
      spendItemRepository: SpendItemRepository(spendBox),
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
    'Schulte completion applies one durable reward and retries idempotently',
    () async {
      await preferences.setBrainGameAccumulatedSeconds(250);

      final first = await controller.finishSchulte(
        elapsedSeconds: 50,
        operationKey: 'recover:schulte:round-1',
      );
      final attentionAfterFirst = controller.attention;

      expect(first.rewardsEarned, 1);
      expect(first.accumulatedSeconds, 0);
      expect(preferences.brainGameAccumulatedSeconds, 0);
      expect(preferences.brainGameCompletionReceipt, isNotNull);
      expect(
        attentionRepository
            .getAll()
            .where((record) => record.operationKey == 'recover:schulte:round-1')
            .length,
        1,
      );

      final retry = await controller.finishSchulte(
        elapsedSeconds: 50,
        operationKey: 'recover:schulte:round-1',
      );

      expect(retry.rewardsEarned, 1);
      expect(controller.attention, closeTo(attentionAfterFirst, 0.000001));
      expect(preferences.brainGameAccumulatedSeconds, 0);
      expect(
        attentionRepository
            .getAll()
            .where((record) => record.operationKey == 'recover:schulte:round-1')
            .length,
        1,
      );
      expect(
        BrainGameCompletionReceipt.tryParse(
          preferences.brainGameCompletionReceipt,
        )?.isComplete,
        isTrue,
      );
    },
  );

  test(
    'Stroop completion persists its own score and stable operation key',
    () async {
      final result = await controller.finishStroop(
        correctAnswers: 15,
        totalRounds: 15,
        averageMilliseconds: 900,
        elapsedSeconds: EconomyConfig.brainGameThresholdSeconds,
        operationKey: 'recover:stroop:round-9',
      );

      expect(result.score, 100);
      expect(result.rewardsEarned, 1);
      expect(preferences.brainGameAccumulatedSeconds, 0);
      final receipt = BrainGameCompletionReceipt.tryParse(
        preferences.brainGameCompletionReceipt,
      );
      expect(receipt?.detail, 'Stroop effect');
      expect(receipt?.operationKey, 'recover:stroop:round-9');
      expect(receipt?.isComplete, isTrue);
      expect(
        attentionRepository
            .getAll()
            .where((record) => record.operationKey == 'recover:stroop:round-9')
            .length,
        1,
      );
    },
  );

  test(
    'concurrent finish retries for the same round cannot duplicate a reward',
    () async {
      await preferences.setBrainGameAccumulatedSeconds(0);

      final results = await Future.wait([
        controller.finishSchulte(
          elapsedSeconds: EconomyConfig.brainGameThresholdSeconds,
          operationKey: 'recover:schulte:concurrent-round',
        ),
        controller.finishSchulte(
          elapsedSeconds: EconomyConfig.brainGameThresholdSeconds,
          operationKey: 'recover:schulte:concurrent-round',
        ),
      ]);

      expect(results.map((result) => result.rewardsEarned), [1, 1]);
      expect(
        attentionRepository
            .getAll()
            .where(
              (record) =>
                  record.operationKey == 'recover:schulte:concurrent-round',
            )
            .length,
        1,
      );
      expect(preferences.brainGameAccumulatedSeconds, 0);
    },
  );

  test('recovery is idempotent if attention commit succeeded before receipt update', () async {
    const operationKey = 'recover:stroop:crash-after-attention';
    const elapsedSeconds = 180;
    const priorSeconds = 120;
    const remainingSeconds = 0;
    const score = 88;
    final attentionBefore = controller.attention;
    final receipt = BrainGameCompletionReceipt(
      operationKey: operationKey,
      detail: 'Stroop effect',
      score: score,
      elapsedSeconds: elapsedSeconds,
      rewardsEarned: 1,
      attentionGain: EconomyConfig.brainGameAttentionGain,
      remainingSeconds: remainingSeconds,
      attentionBefore: attentionBefore,
    );
    await preferences.setBrainGameAccumulatedSeconds(priorSeconds);
    await preferences.setBrainGameCompletionReceipt(
      jsonEncode(receipt.toJson()),
    );

    // Simulate process death after the durable attention ledger write but
    // before the receipt was updated to rewardApplied=true.
    await attentionService.apply(
      event: AttentionEventEnum.recover,
      delta: EconomyConfig.brainGameAttentionGain,
      detail: 'Stroop effect',
      operationKey: operationKey,
      durationSeconds: elapsedSeconds,
      score: score,
    );
    final afterFirstCommit = controller.attention;

    // Recreate the coordinator as a process restart would. The persisted
    // receipt and Attention ledger, not in-memory flags, must drive recovery.
    controller.dispose();
    await Future<void>.delayed(Duration.zero);
    controller = FocusController(
      attentionService: attentionService,
      attentionRepository: attentionRepository,
      progressRepository: progressRepository,
      spendItemRepository: SpendItemRepository(spendBox),
      preferences: preferences,
      clock: clock,
      idGenerator: idGenerator,
    );

    final recovered = await controller.recoverPendingBrainGameCompletion();
    expect(recovered, isNotNull);
    expect(recovered!.rewardsEarned, 1);
    expect(controller.attention, closeTo(afterFirstCommit, 0.000001));
    expect(preferences.brainGameAccumulatedSeconds, remainingSeconds);
    expect(
      attentionRepository
          .getAll()
          .where((record) => record.operationKey == operationKey)
          .length,
      1,
    );

    final retry = await controller.recoverPendingBrainGameCompletion();
    expect(retry, isNotNull);
    expect(controller.attention, closeTo(afterFirstCommit, 0.000001));
    expect(preferences.brainGameAccumulatedSeconds, remainingSeconds);
    expect(
      attentionRepository
          .getAll()
          .where((record) => record.operationKey == operationKey)
          .length,
      1,
    );
  });

  test(
    'recovery commits a receipt that was saved before the reward write',
    () async {
      const operationKey = 'recover:schulte:crash-before-attention';
      const elapsedSeconds = 300;
      final attentionBefore = controller.attention;
      await preferences.setBrainGameAccumulatedSeconds(0);
      await preferences.setBrainGameCompletionReceipt(
        jsonEncode(
          BrainGameCompletionReceipt(
            operationKey: operationKey,
            detail: 'Schulte table',
            score: 0,
            elapsedSeconds: elapsedSeconds,
            rewardsEarned: 1,
            attentionGain: EconomyConfig.brainGameAttentionGain,
            remainingSeconds: 0,
            attentionBefore: attentionBefore,
          ).toJson(),
        ),
      );

      final recovered = await controller.recoverPendingBrainGameCompletion();

      expect(recovered, isNotNull);
      expect(recovered!.rewardsEarned, 1);
      expect(preferences.brainGameAccumulatedSeconds, 0);
      expect(
        attentionRepository
            .getAll()
            .where((record) => record.operationKey == operationKey)
            .length,
        1,
      );
    },
  );

  test(
    'corrupted brain-game receipt fails closed without overwriting it',
    () async {
      final shared = await SharedPreferences.getInstance();
      await shared.setString(
        PrefKeys.brainGameCompletionReceipt,
        '{broken-json',
      );

      await expectLater(
        controller.recoverPendingBrainGameCompletion(),
        throwsA(isA<StateError>()),
      );
      expect(preferences.brainGameCompletionReceipt, '{broken-json');
      expect(attentionRepository.getAll(), isEmpty);
    },
  );

  test('a new round cannot overwrite an incomplete prior receipt', () async {
    await preferences.setBrainGameCompletionReceipt(
      jsonEncode(
        BrainGameCompletionReceipt(
          operationKey: 'recover:schulte:pending-old',
          detail: 'Schulte table',
          score: 50,
          elapsedSeconds: 30,
          rewardsEarned: 0,
          attentionGain: 0,
          remainingSeconds: 30,
          attentionBefore: controller.attention,
          rewardApplied: true,
          accumulatorSaved: false,
        ).toJson(),
      ),
    );

    final pendingBeforeRetry = BrainGameCompletionReceipt.tryParse(
      preferences.brainGameCompletionReceipt,
    );
    expect(pendingBeforeRetry?.operationKey, 'recover:schulte:pending-old');
    expect(pendingBeforeRetry?.isComplete, isFalse);

    await expectLater(
      () => controller.finishStroop(
        correctAnswers: 15,
        totalRounds: 15,
        averageMilliseconds: 900,
        elapsedSeconds: 300,
        operationKey: 'recover:stroop:new-round',
      ),
      throwsA(isA<StateError>()),
    );
    expect(
      BrainGameCompletionReceipt.tryParse(
        preferences.brainGameCompletionReceipt,
      )?.operationKey,
      'recover:schulte:pending-old',
    );
    expect(attentionRepository.getAll(), isEmpty);
  });

  test('brain-game completion waits for an in-flight Chess mutation', () async {
    controller.dispose();
    await Future<void>.delayed(Duration.zero);
    final notifications = _BlockingFocusNotifications();
    controller = FocusController(
      attentionService: attentionService,
      attentionRepository: attentionRepository,
      progressRepository: progressRepository,
      spendItemRepository: SpendItemRepository(spendBox),
      preferences: preferences,
      clock: clock,
      idGenerator: idGenerator,
      sessionNotifications: notifications,
    );

    final startFuture = controller.startChessSession(
      mode: 'study',
      url: EconomyConfig.lichessStudyUrl,
    );
    await Future<void>.delayed(Duration.zero);
    expect(controller.isBusy, isTrue);

    var brainGameCompleted = false;
    final brainGameFuture = controller
        .finishSchulte(
          elapsedSeconds: EconomyConfig.brainGameThresholdSeconds,
          operationKey: 'recover:schulte:wait-for-chess',
        )
        .then((result) {
          brainGameCompleted = true;
          return result;
        });
    await Future<void>.delayed(Duration.zero);
    expect(brainGameCompleted, isFalse);
    expect(controller.isBusy, isTrue);

    notifications.chessCheckIn.complete(true);
    await startFuture;
    final outcome = await brainGameFuture;

    expect(outcome.rewardsEarned, 1);
    expect(brainGameCompleted, isTrue);
    expect(controller.isBusy, isFalse);
    expect(controller.activeChessSession, isNotNull);
    expect(
      attentionRepository
          .getAll()
          .where(
            (record) => record.operationKey == 'recover:schulte:wait-for-chess',
          )
          .length,
      1,
    );
  });

  test(
    'disposing Focus releases a brain-game completion waiting on Chess',
    () async {
      controller.dispose();
      await Future<void>.delayed(Duration.zero);
      final notifications = _BlockingFocusNotifications();
      controller = FocusController(
        attentionService: attentionService,
        attentionRepository: attentionRepository,
        progressRepository: progressRepository,
        spendItemRepository: SpendItemRepository(spendBox),
        preferences: preferences,
        clock: clock,
        idGenerator: idGenerator,
        sessionNotifications: notifications,
      );

      final chessStart = controller.startChessSession(
        mode: 'study',
        url: EconomyConfig.lichessStudyUrl,
      );
      await Future<void>.delayed(Duration.zero);
      final brainCompletion = controller.finishSchulte(
        elapsedSeconds: EconomyConfig.brainGameThresholdSeconds,
        operationKey: 'recover:schulte:disposed-controller',
      );
      await Future<void>.delayed(Duration.zero);

      controller.dispose();
      await expectLater(brainCompletion, throwsA(isA<StateError>()));

      // Let the already-started native operation unwind so the test leaves no
      // unresolved asynchronous work behind.
      notifications.chessCheckIn.complete(true);
      await chessStart;
      controller = FocusController(
        attentionService: attentionService,
        attentionRepository: attentionRepository,
        progressRepository: progressRepository,
        spendItemRepository: SpendItemRepository(spendBox),
        preferences: preferences,
        clock: clock,
        idGenerator: idGenerator,
      );
    },
  );
}
