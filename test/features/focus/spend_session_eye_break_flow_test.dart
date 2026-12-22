import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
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
import 'package:life_game/core/services/overlay_queue.dart';
import 'package:life_game/core/services/screen_time_tracker.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/features/focus/presentation/controllers/focus_controller.dart';
import 'package:life_game/features/focus/presentation/screens/spend_session_screen.dart';

import '../../test_helpers/screen_util_test_harness.dart';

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
  late _ControlledOverlayQueue overlayQueue;
  late ScreenTimeTracker tracker;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    tempDirectory = await Directory.systemTemp.createTemp(
      'life-game-spend-eye-break-',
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
    final progressRepository = ProgressRepository(progressBox);
    final attentionRepository = AttentionRepository(attentionBox);
    final manualClock = ManualClock(DateTime.utc(2026, 12, 22, 8));
    clock = GuardedClock(manualClock);
    final idGenerator = IdGenerator(clock: clock, random: Random(17));
    preferences = PreferencesManager(await SharedPreferences.getInstance());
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
    );

    overlayQueue = _ControlledOverlayQueue();
    tracker = ScreenTimeTracker(
      preferences: preferences,
      overlayVisibility: overlayQueue.visibility,
    );
  });

  testWidgets(
    'successful Eye Break resumes the same Spend session and completes the request',
    (tester) async {
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
        tracker.dispose();
        overlayQueue.dispose();
        controller.dispose();
        await tester.runAsync(() async {
          await Hive.close();
          await tempDirectory.delete(recursive: true);
        });
      });
      await tester.runAsync(() async {
        await _startSession(spendRepository, controller, id: 'reading');
      });
      final originalSessionId = controller.activeSpendSession!.id;
      await _mountSpendScreen(tester, controller, clock, tracker, overlayQueue);

      await _requestBreakAndWaitForOverlay(tester, tracker, overlayQueue);

      expect(controller.activeSpendSession!.id, originalSessionId);
      expect(controller.activeSpendSession!.isPaused, isTrue);
      expect(
        controller.activeSpendSession!.pauseReason,
        SpendPauseReason.eyeBreak,
      );

      overlayQueue.result.complete(true);
      await _waitForAsyncState(
        tester,
        () =>
            !tracker.isBreakPending &&
            controller.activeSpendSession?.isPaused == false,
        reason: 'The successful Eye Break should resume and complete.',
      );

      expect(controller.activeSpendSession!.id, originalSessionId);
      expect(controller.activeSpendSession!.isPaused, isFalse);
      expect(tracker.isBreakPending, isFalse);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'overlay presentation failure resumes Spend but keeps the recovery request pending',
    (tester) async {
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
        tracker.dispose();
        overlayQueue.dispose();
        controller.dispose();
        await tester.runAsync(() async {
          await Hive.close();
          await tempDirectory.delete(recursive: true);
        });
      });
      await tester.runAsync(() async {
        await _startSession(spendRepository, controller, id: 'writing');
      });
      final originalSessionId = controller.activeSpendSession!.id;
      await _mountSpendScreen(tester, controller, clock, tracker, overlayQueue);

      await _requestBreakAndWaitForOverlay(tester, tracker, overlayQueue);
      expect(controller.activeSpendSession!.isPaused, isTrue);

      overlayQueue.result.complete(null);
      await _waitForAsyncState(
        tester,
        () => controller.activeSpendSession?.isPaused == false,
        reason: 'Spend should resume after overlay presentation fails.',
      );

      expect(controller.activeSpendSession!.id, originalSessionId);
      expect(controller.activeSpendSession!.isPaused, isFalse);
      expect(tracker.isBreakPending, isTrue);
      expect(
        tracker.breakOrigin,
        EyeBreakRequestOrigin.interruptedSessionRecovery,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'a stale Eye Break callback never resumes a replacement Spend session',
    (tester) async {
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
        tracker.dispose();
        overlayQueue.dispose();
        controller.dispose();
        await tester.runAsync(() async {
          await Hive.close();
          await tempDirectory.delete(recursive: true);
        });
      });
      await tester.runAsync(() async {
        await _startSession(spendRepository, controller, id: 'first-activity');
      });
      final originalSessionId = controller.activeSpendSession!.id;
      await _mountSpendScreen(tester, controller, clock, tracker, overlayQueue);

      await _requestBreakAndWaitForOverlay(tester, tracker, overlayQueue);
      expect(controller.activeSpendSession!.isPaused, isTrue);

      await tester.runAsync(() async {
        await controller.discardSpend();
        await _startSession(
          spendRepository,
          controller,
          id: 'replacement-activity',
        );
      });
      final replacementSessionId = controller.activeSpendSession!.id;
      expect(replacementSessionId, isNot(originalSessionId));

      overlayQueue.result.complete(true);
      await _waitForAsyncState(
        tester,
        () =>
            !tracker.isBreakPending &&
            controller.activeSpendSession?.isPaused == false,
        reason: 'The replacement Spend session should remain running.',
      );

      expect(controller.activeSpendSession!.id, replacementSessionId);
      expect(controller.activeSpendSession!.isPaused, isFalse);
      expect(tracker.isBreakPending, isFalse);
      expect(tester.takeException(), isNull);
    },
  );
}

Future<void> _startSession(
  SpendItemRepository repository,
  FocusController controller, {
  required String id,
}) async {
  final activity = SpendItemModel(
    id: id,
    presetKey: id,
    name: 'Test ${id.replaceAll('-', ' ')}',
    lossPer10Min: 5,
    archived: false,
    order: 0,
  );
  await repository.save(activity);
  await controller.startSpend(item: activity, targetSeconds: 600);
}

Future<void> _mountSpendScreen(
  WidgetTester tester,
  FocusController controller,
  GuardedClock clock,
  ScreenTimeTracker tracker,
  OverlayQueue overlayQueue,
) async {
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  await tester.pumpWidget(
    withScreenUtil(
      (_) => MultiProvider(
        providers: [
          ChangeNotifierProvider<FocusController>.value(value: controller),
          Provider<GuardedClock>.value(value: clock),
          Provider<ScreenTimeTracker>.value(value: tracker),
          Provider<OverlayQueue>.value(value: overlayQueue),
        ],
        child: MaterialApp(
          theme: AppTheme.dark,
          home: const SpendSessionScreen(),
        ),
      ),
    ),
  );
  await tester.pump();
}

Future<void> _requestBreakAndWaitForOverlay(
  WidgetTester tester,
  ScreenTimeTracker tracker,
  _ControlledOverlayQueue overlayQueue,
) async {
  expect(
    tracker.isTracking,
    isTrue,
    reason: 'The mounted Spend screen should own an active tracking scope.',
  );

  // Start the callback in a real async zone. _runEyeBreak awaits a
  // SharedPreferences write while pausing Spend; running only the setup in
  // runAsync is not enough because this request starts that async chain.
  await tester.runAsync(() async {
    tracker.requestBreak();
    await overlayQueue.requested.future.timeout(
      const Duration(seconds: 5),
      onTimeout: () => throw TimeoutException(
        'SpendSessionScreen did not request the Eye Break overlay.',
      ),
    );
  });
  await tester.pump();
  expect(overlayQueue.enqueueCount, 1);
}

Future<void> _waitForAsyncState(
  WidgetTester tester,
  bool Function() condition, {
  required String reason,
}) async {
  await tester.runAsync(() async {
    final stopwatch = Stopwatch()..start();
    while (!condition()) {
      if (stopwatch.elapsed >= const Duration(seconds: 5)) {
        throw TimeoutException(reason);
      }
      await Future<void>.delayed(const Duration(milliseconds: 1));
    }
  });
  await tester.pump();
}

class _ControlledOverlayQueue extends OverlayQueue {
  final Completer<void> requested = Completer<void>();
  final Completer<bool?> result = Completer<bool?>();
  int enqueueCount = 0;

  @override
  Future<T?> enqueue<T>(
    Future<T?> Function() present, {
    bool priority = false,
    bool Function()? onPriorityRequest,
  }) {
    enqueueCount++;
    if (!requested.isCompleted) requested.complete();
    return result.future.then<T?>((value) => value as T?);
  }
}
